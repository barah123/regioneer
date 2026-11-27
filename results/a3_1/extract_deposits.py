"""A3.1 extension - extract 16S from standalone nuccore deposit records (the "deposits_16s"
analysis tier, D43's deposits column, D61's R01-R05, D13's original 12.4-depth basis).

A DIFFERENT QUERY ROUTE from extract_16s.py's assembly-feature extraction: nuccore records
(standalone GenBank/RefSeq 16S submissions) rather than rRNA features inside complete-genome
assemblies. D13's error curve was fitted "with one 16S sequence contributed per organism" on
these records' predecessor lineage - not on genome-derived copy counts - so this extraction, not
A3.1's, is what the deposits_16s tier's depth-13 threshold actually governs.

QUERY, verified against results/a1_5/fetch_coverage.py and reconciled against its cached
results/a1_5/cov_*.json before anything was built on it (Phocaeicola vulgatus: live query 160,
cached deposit_16S 160, exact match):

    txid<N>[Organism:exp] AND "16S ribosomal RNA"[Title] AND 1200:1600[SLEN]

The SLEN window is the EXACT filter already decided and already baked into D43's percentages.
It is kept as the query-level filter here (not loosened to fetch-then-flag the way extract_16s.py
does for assemblies) specifically BECAUSE changing it would silently redefine a tier whose
coverage numbers are already in DECISIONS.md - the opposite failure from A3.1's assembly route,
where no number existed yet to disturb.

TWO RECORD-LEVEL DEFECTS FOUND BEFORE ANY DATA WAS FETCHED, by sampling real deflines rather
than assuming the format:

  1. curl treats unescaped [ and ] in a URL as its own glob-range syntax. Every count in the
     first version of census_deposits.py failed for this reason; fixed with urllib.parse.quote
     and --globoff, verified against the project's own working precedent (a1_0_scripts/genomes.py).
  2. 11 of 200 (5.5%) of a sampled Escherichia coli batch are PDB STRUCTURE RECORDS
     (">pdb|9TKO|D1 Chain D1, 16S ribosomal RNA"), not GenBank isolate submissions - no strain,
     no isolate, a crystallography chain rather than an organism's deposited sequence. These are
     EXCLUDED, with a recorded reason, not silently skipped and not forced into the isolate
     schema. A second defline pattern uses "isolate <X>" rather than "strain <X>"; both are
     parsed.

ZERO VERSUS MISSING (D66), carried from extract_16s.py: every species carries a mandatory
status; `n_seq = 0` with status `no_deposits` is a MEASUREMENT; any other status with n_seq = 0
is MISSING DATA naming the failed request; a species is `ok` only when every batch succeeded,
one failure making it `partial` with counts recorded as A FLOOR.

RESUMABLE, per species: one JSON (status, record list) plus one gzipped FASTA.

QC (protocol section 6.4): length screen against the ACTUAL extracted sequence length (not
trusted from the query's SLEN filter, which indexes a server-side field that could in principle
disagree with what is actually fetched) and no-unresolved-bases are checked and recorded per
record; nothing is dropped. Orientation and chimera screening need a tool this project has not
chosen (Q23) and are recorded as NOT EVALUATED rather than claimed.
"""
import csv, gzip, hashlib, json, os, re, subprocess, sys, time, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
CACHE = os.path.join(HERE, "deposits")
E = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils"
TERM_TAIL = ' AND "16S ribosomal RNA"[Title] AND 1200:1600[SLEN]'
PAUSE_SEARCH = 0.40
PAUSE_FETCH = 0.40
BATCH = 150
RETRIEVED = time.strftime("%Y-%m-%d")
TAXVER = "NCBI taxonomy retrieved 2026-11-24 (DECISIONS.md D44)"
TERMINAL = ("ok", "no_deposits")

QC_MIN, QC_MAX = 1200, 1800   # protocol section 6.4, independent of the query's own 1200:1600
CONCRETE = set("ACGT")

STRAIN_RE = re.compile(r"\b(?:strain|isolate)\s+([^,]+?)\s+16S", re.IGNORECASE)


def curl(url, tries=6, timeout="60"):
    """Retries BOTH a transport failure and NCBI's rate-limit response, which looks like
    success to curl (HTTP 200, non-empty body) but is not the requested format - a bare
    `{"error":"API rate limit exceeded",...}` JSON body in place of FASTA text. Found live:
    the first 150-id efetch batch of the Phocaeicola vulgatus smoke test returned exactly this,
    was NOT caught by the original check (returncode 0, non-empty stdout), and silently became
    "0 records parsed from a non-empty response" rather than a retried failure. Checked for
    explicitly here rather than only by the caller noticing a record-count mismatch afterward.
    """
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


def esearch_all(taxid):
    """Every UID for one taxid's deposit query, paged. (ids, declared_total, error)."""
    term = "txid%s[Organism:exp]%s" % (taxid, TERM_TAIL)
    ids, total, start = [], None, 0
    while True:
        url = "%s/esearch.fcgi?db=nuccore&term=%s&retstart=%d&retmax=200&retmode=json" % (
            E, urllib.parse.quote(term), start)
        raw, err = curl(url)
        time.sleep(PAUSE_SEARCH)
        if err:
            return ids, total, err
        try:
            d = json.loads(raw)
            r = d["esearchresult"]
        except Exception as e:
            return ids, total, "unparseable esearch response: %s" % e
        if total is None:
            total = int(r.get("count", 0))
        page = r.get("idlist", [])
        ids.extend(page)
        start += len(page)
        if not page or start >= total:
            break
    return ids, total, ""


def efetch_fasta(ids):
    """One batch of nuccore UIDs as FASTA text. Returns (text, error)."""
    url = "%s/efetch.fcgi?db=nuccore&id=%s&rettype=fasta&retmode=text" % (E, ",".join(ids))
    raw, err = curl(url, timeout="90")
    return raw, err


def parse_fasta(text):
    """Yields (header, sequence) pairs."""
    hdr, buf = None, []
    for line in text.splitlines():
        if line.startswith(">"):
            if hdr is not None:
                yield hdr, "".join(buf)
            hdr, buf = line[1:], []
        elif hdr is not None:
            buf.append(line)
    if hdr is not None:
        yield hdr, "".join(buf)


def qc(seq):
    n = len(seq)
    amb = sorted({c for c in seq} - CONCRETE)
    return {"length": n, "length_in_range": QC_MIN <= n <= QC_MAX,
            "ambiguous_bases": "".join(amb), "no_ambiguous_bases": not amb,
            "orientation_evaluated": False, "chimera_evaluated": False,
            "passes_6_4_evaluated_dimensions": (QC_MIN <= n <= QC_MAX) and not amb}


def classify(header):
    """(accession, isolate_or_strain, record_type). record_type: 'genomic', 'pdb', 'unparsed'."""
    if header.startswith("pdb|"):
        parts = header.split("|")
        acc = "pdb:" + (parts[1] if len(parts) > 1 else header[:20])
        return acc, None, "pdb"
    acc = header.split(" ", 1)[0]
    m = STRAIN_RE.search(header)
    if m:
        return acc, m.group(1).strip(), "genomic"
    return acc, None, "unparsed"


def do_species(row):
    taxid = row["ncbi_taxid"]
    rec = {"label": row["label"], "taxid": taxid, "ncbi_name": row["ncbi_name"],
           "habitats": row["habitats"], "retrieved": RETRIEVED, "taxonomy_version": TAXVER,
           "route": ("NCBI nuccore, title-matched 16S ribosomal RNA deposits, "
                     "1200:1600[SLEN] (D43/D61's declared deposits_16s frame)"),
           "query_term_tail": TERM_TAIL,
           "status": None, "status_detail": "",
           "n_declared": None, "n_listed": 0, "n_fetched": 0, "n_failed_batches": 0,
           "n_pdb_excluded": 0, "n_unparsed_strain": 0,
           "n_seq": 0, "n_seq_passing_6_4_evaluated_dimensions": 0,
           "records": []}
    ids, total, err = esearch_all(taxid)
    rec["n_declared"] = total
    rec["n_listed"] = len(ids)
    if err:
        rec["status"] = "search_failed"
        rec["status_detail"] = err
        return rec, []
    if total == 0 and not ids:
        rec["status"] = "no_deposits"
        rec["status_detail"] = "the query succeeded and returned no 16S deposit in 1200:1600 nt"
        return rec, []
    if total is not None and len(ids) != total:
        rec["status"] = "search_incomplete"
        rec["status_detail"] = "listed %d of %d declared UIDs" % (len(ids), total)
        return rec, []

    seqs = []
    for i in range(0, len(ids), BATCH):
        chunk = ids[i:i + BATCH]
        text, ferr = efetch_fasta(chunk)
        time.sleep(PAUSE_FETCH)
        if ferr:
            rec["n_failed_batches"] += 1
            continue
        got = list(parse_fasta(text))
        if len(got) != len(chunk):
            rec["n_failed_batches"] += 1
        rec["n_fetched"] += len(got)
        for hdr, seq in got:
            acc, strain, rtype = classify(hdr)
            if rtype == "pdb":
                rec["n_pdb_excluded"] += 1
                rec["records"].append({"accession": acc, "record_type": "pdb",
                                       "excluded": True,
                                       "excluded_reason": "PDB structure chain, not a "
                                       "GenBank isolate deposit", "header": hdr[:120]})
                continue
            if strain is None:
                rec["n_unparsed_strain"] += 1
            isolate_group = "%s|%s" % (row["label"], strain if strain else acc)
            q = qc(seq)
            seqs.append({
                "taxid": taxid, "label": row["label"], "accession": acc,
                "isolate_group": isolate_group, "strain_parsed": strain,
                "record_type": rtype, "length": q["length"],
                "seq_md5": hashlib.md5(seq.encode()).hexdigest(), "qc": q, "seq": seq,
            })
            rec["records"].append({k: v for k, v in seqs[-1].items() if k != "seq"})

    rec["n_seq"] = len(seqs)
    rec["n_seq_passing_6_4_evaluated_dimensions"] = sum(
        1 for s in seqs if s["qc"]["passes_6_4_evaluated_dimensions"])
    if rec["n_failed_batches"]:
        rec["status"] = "partial"
        rec["status_detail"] = ("%d of %d batches failed or returned fewer records than "
                                "requested; counts below are a FLOOR, not a measurement"
                                % (rec["n_failed_batches"],
                                   (len(ids) + BATCH - 1) // BATCH))
    elif not seqs and rec["n_pdb_excluded"]:
        rec["status"] = "only_pdb_records"
        rec["status_detail"] = ("every matching record was a PDB structure chain; no isolate "
                                "deposit was found")
    elif not seqs:
        rec["status"] = "no_usable_records"
        rec["status_detail"] = "records were listed but none could be fetched or parsed"
    else:
        rec["status"] = "ok"
    return rec, seqs


def main(argv):
    os.makedirs(CACHE, exist_ok=True)
    rows = [r for r in csv.DictReader(open(CROSSWALK), delimiter="\t") if r["ncbi_taxid"]]
    seen, todo = set(), []
    for r in sorted(rows, key=lambda x: x["label"]):
        if r["ncbi_taxid"] in seen:
            continue
        seen.add(r["ncbi_taxid"])
        todo.append(r)
    print("%d distinct taxids from %d labels" % (len(todo), len(rows)), flush=True)

    done = retried = 0
    for i, r in enumerate(todo, 1):
        jp = os.path.join(CACHE, "deposit_%s.json" % r["ncbi_taxid"])
        if os.path.exists(jp):
            try:
                prev = json.load(open(jp))
            except Exception:
                prev = {}
            if prev.get("status") in TERMINAL:
                done += 1
                continue
            retried += 1
        rec, seqs = do_species(r)
        if seqs:
            fp = os.path.join(CACHE, "seq_%s.fna.gz" % r["ncbi_taxid"])
            with gzip.open(fp, "wt") as fh:
                for s in seqs:
                    fh.write(">%s|%s|%s|len%d\n%s\n" % (
                        s["taxid"], s["accession"], s["seq_md5"][:8], s["length"], s["seq"]))
            rec["sequence_file"] = os.path.basename(fp)
        with open(jp, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)
        print("  %4d/%d  %-11s %-26s decl=%s seq=%d pdb=%d  %s" % (
            i, len(todo), r["ncbi_taxid"], r["ncbi_name"][:26],
            rec["n_declared"], rec["n_seq"], rec["n_pdb_excluded"], rec["status"]), flush=True)

    print("done. %d already terminal, %d retried this pass" % (done, retried), flush=True)
    return 0


def heal():
    paths = sorted(__import__("glob").glob(os.path.join(CACHE, "deposit_*.json")))
    todo = [p for p in paths if json.load(open(p)).get("status") not in TERMINAL]
    print("%d species to heal" % len(todo), flush=True)
    for p in todo:
        rec = json.load(open(p))
        row = {"label": rec["label"], "ncbi_taxid": rec["taxid"], "ncbi_name": rec["ncbi_name"],
               "habitats": rec["habitats"]}
        new_rec, seqs = do_species(row)
        if seqs:
            fp = os.path.join(CACHE, "seq_%s.fna.gz" % rec["taxid"])
            with gzip.open(fp, "wt") as fh:
                for s in seqs:
                    fh.write(">%s|%s|%s|len%d\n%s\n" % (
                        s["taxid"], s["accession"], s["seq_md5"][:8], s["length"], s["seq"]))
            new_rec["sequence_file"] = os.path.basename(fp)
        new_rec["healed"] = RETRIEVED
        with open(p, "w") as fh:
            json.dump(new_rec, fh, indent=1, sort_keys=True)
        print("  %-9s %-28s -> %s" % (rec["taxid"], rec["ncbi_name"][:28], new_rec["status"]),
              flush=True)
    print("done", flush=True)
    return 0


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "heal":
        sys.exit(heal())
    sys.exit(main(sys.argv))
