"""Determine and correct standalone-deposit orientation, from each record's own GenBank feature
annotation - not from an empirical anchor heuristic, and not left as "unknown".

THE DEFECT THIS FIXES. extract_deposits.py fetched FASTA only. FASTA carries no strand
information, so every deposit was stored with strand="unknown", which reference_store()
correctly refused (it requires + or -) - caught only when the first five-habitat run under
this tier crashed. Before writing a cheap fix, the actual risk was measured: ispcr_one() searches
the TEMPLATE AS GIVEN ONLY - it reverse-complements the PRIMER, never the template - so a
sequence stored backwards would silently report no_usable_product, a false negative that reads
exactly like the real primer-mismatch finding of Q29. That makes orientation a correctness
question, not a cosmetic one.

An empirical two-anchor probe (the same 15-mers used to spot-check the complete-genome store's
ceiling=1.0000 results) was tried first and mostly failed to resolve anything: 87.6% of 50,751
sequences hit neither anchor, almost certainly because many standalone deposits are partial
clones that do not span the anchors' absolute gene positions, not because they are misoriented.
Of the rest, only 14 (0.03%) showed a confident reverse signal. One of those 14 (AY568501.1,
Acinetobacter radioresistens) was checked directly against its own GenBank record and reads
`rRNA  complement(<1..>1257)` - confirming the anchor probe found a REAL case, but the method is
too underpowered on partial records to trust at scale, so it is not used as the deciding check.

THE RIGHT CHECK, verified directly rather than inferred: each record's own rRNA feature
location, read from GenBank format (`rettype=gb`), exactly mirroring what A3.1's
strand_and_coords() already does for genome-derived features - `complement(a..b)` means the
deposited ORIGIN sequence is the complementary strand to the gene's sense strand, so the stored
sequence is reverse-complemented before use and strand is recorded as "-"; no complement()
means strand "+", and the sequence is stored as deposited. This keeps `strand`'s MEANING the
same across provenance_tier A and B, even though A's source format (a genome feature, already
given in RNA sense orientation by NCBI's own extraction) and B's source format (the record AS
the submitter deposited it) differ.

PDB structure chains (already excluded in extract_deposits.py, before this script runs) cannot
be fetched in GenBank format at all - verified directly, `rettype=gb` on a PDB chain id returns
an XML error body, not a flatfile - which is a second, independent confirmation that they are a
different kind of record and were right to exclude upstream rather than carry into this step.

Operates on the EXISTING cache in results/a3_1/deposits/: reads each species' cached JSON and
FASTA, looks up GenBank location for every genomic-classified record, flips and re-writes in
place. Resumable: a species already marked oriented=True is skipped on a re-run.
"""
import glob, gzip, json, os, re, subprocess, sys, time, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "deposits")
E = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils"
BATCH = 100
PAUSE = 0.40
COMP = {"A": "T", "C": "G", "G": "C", "T": "A", "N": "N"}
LOC_RE = re.compile(r"^\s+rRNA\s+(complement\()?[<>]?\d+\.\.[<>]?\d+\)?", re.MULTILINE)
ACC_RE = re.compile(r"^ACCESSION\s+(\S+)", re.MULTILINE)


def revcomp(seq):
    return "".join(COMP.get(c, "N") for c in reversed(seq))


def curl(url, tries=6, timeout="90"):
    for attempt in range(tries):
        r = subprocess.run(["curl", "-sL", "--globoff", "--max-time", timeout, url],
                           capture_output=True, text=True)
        if r.returncode == 0 and r.stdout.strip():
            if '"error":"API rate limit exceeded"' in r.stdout[:200]:
                time.sleep(2.0 * (attempt + 1))
                continue
            return r.stdout, ""
        time.sleep(1.5 * (attempt + 1))
    return None, "curl failed after %d attempts" % tries


def strands_for(accessions):
    """accession -> ('+' or '-', None on failure), via one batch GB-format efetch."""
    out = {}
    url = "%s/efetch.fcgi?db=nuccore&id=%s&rettype=gb&retmode=text" % (
        E, urllib.parse.quote(",".join(accessions)))
    text, err = curl(url)
    if err:
        return out, err
    for block in text.split("\n//"):
        am = ACC_RE.search(block)
        if not am:
            continue
        lm = LOC_RE.search(block)
        if not lm:
            continue
        out[am.group(1)] = "-" if lm.group(1) else "+"
    return out, ""


def load_species(taxid):
    jp = os.path.join(CACHE, "deposit_%s.json" % taxid)
    fp = os.path.join(CACHE, "seq_%s.fna.gz" % taxid)
    rec = json.load(open(jp))
    seqs = {}
    if os.path.exists(fp):
        hdr, buf = None, []
        with gzip.open(fp, "rt") as fh:
            for line in fh:
                line = line.rstrip()
                if line.startswith(">"):
                    if hdr:
                        seqs[hdr] = "".join(buf)
                    hdr, buf = line[1:], []
                elif hdr:
                    buf.append(line)
            if hdr:
                seqs[hdr] = "".join(buf)
    return jp, fp, rec, seqs


def main():
    paths = sorted(glob.glob(os.path.join(CACHE, "deposit_*.json")))
    todo = [p for p in paths if not json.load(open(p)).get("oriented")]
    print("%d of %d species need orientation" % (len(todo), len(paths)), flush=True)

    n_flipped_total = n_unresolved_total = 0
    for i, jp in enumerate(todo, 1):
        taxid = os.path.basename(jp)[len("deposit_"):-len(".json")]
        jp, fp, rec, seqs = load_species(taxid)
        genomic = [r for r in rec.get("records", []) if r.get("record_type") == "genomic"]
        accs = [r["accession"] for r in genomic]

        strand_by_acc, unresolved = {}, []
        for b in range(0, len(accs), BATCH):
            chunk = accs[b:b + BATCH]
            got, err = strands_for(chunk)
            time.sleep(PAUSE)
            if err:
                unresolved.extend(chunk)
                continue
            strand_by_acc.update(got)
            unresolved.extend(c for c in chunk if c not in got)

        n_flipped = n_plus = 0
        new_seqs = {}
        for r in genomic:
            key = "%s|%s|%s|len%d" % (taxid, r["accession"], r["seq_md5"][:8], r["length"])
            seq = seqs.get(key)
            if seq is None:
                continue
            # GB's ACCESSION line carries no version suffix (AY568501, not AY568501.1);
            # the FASTA-derived accession does. Matched on the base accession, found live when
            # the first lookup silently returned None for every record in the smoke test.
            base_acc = r["accession"].split(".")[0]
            s = strand_by_acc.get(base_acc)
            if s == "-":
                seq = revcomp(seq)
                n_flipped += 1
                # seq_md5 is a content checksum, not a history field - if it still names the
                # pre-flip hash after the stored sequence changes, it no longer verifies what
                # is actually stored. Recomputed here; `strand` is the separate, correct place
                # to record that this record was originally submitted on the other strand.
                import hashlib
                r["seq_md5"] = hashlib.md5(seq.encode()).hexdigest()
            elif s == "+":
                n_plus += 1
            r["strand"] = s if s else "unresolved"
            new_key = "%s|%s|%s|len%d" % (taxid, r["accession"], r["seq_md5"][:8], len(seq))
            new_seqs[new_key] = seq

        rec["oriented"] = True
        rec["n_strand_plus"] = n_plus
        rec["n_strand_flipped"] = n_flipped
        rec["n_strand_unresolved"] = len(unresolved)
        rec["strand_unresolved_accessions"] = unresolved[:20]
        if new_seqs:
            with gzip.open(fp, "wt") as fh:
                for key, seq in new_seqs.items():
                    fh.write(">%s\n%s\n" % (key, seq))
        with open(jp, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)

        n_flipped_total += n_flipped
        n_unresolved_total += len(unresolved)
        if i % 25 == 0 or i == len(todo):
            print("  %d/%d  taxid=%-9s +=%d flipped=%d unresolved=%d"
                  % (i, len(todo), taxid, n_plus, n_flipped, len(unresolved)), flush=True)

    print("done. total flipped=%d  total unresolved=%d" % (n_flipped_total, n_unresolved_total),
          flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
