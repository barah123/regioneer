"""A3.1 step 2 - extract 16S from complete RefSeq genomes for every panel species.

The locked primary extraction route, under D63: read RefSeq's own annotated rRNA features from
each assembly's `*_rna_from_genomic.fna.gz` and keep the records annotated as 16S ribosomal RNA.
No per-species cap. Measured on GCF_000012825.1, that file is 6,983 bytes against 1,533,562 for
the whole assembly, so the route costs of order 123 MB over 17,596 assemblies rather than 26 GB,
and Escherichia coli's 5,597 assemblies are parsing rather than a sample-size problem.

FRAME. Complete RefSeq genomes only (`assembly_level=complete_genome`). That is the frame D43
already declares for the complete-genome tier and the one D33's 2.00x multiplier and the >=7
boundary were computed on. It is not a choice made here. 174 of 483 panel species have no
complete genome at all; that is a measured zero and is recorded as one, not as a failure.

KEYED ON TAXID, not on name. Taxids come from `results/taxonomy_crosswalk.tsv`, resolved against
D44's declared NCBI version. Name queries would reintroduce the retired-name problem A3.2
measured, where 41 labels returned zero hits under every query form.

ZERO VERSUS MISSING (D66). This is where that check bites hardest in the whole project. 174
species legitimately have zero sequences, so a failed fetch recording zero would blend into an
expected pattern and be invisible - exactly what the HTTP 400 did to the census. Therefore:

  * every species record carries a mandatory `status`, and a count is never reported without it;
  * `n_16s = 0` with status `no_complete_genomes` is a MEASUREMENT;
  * `n_16s = 0` with any other status is MISSING DATA and says which request failed;
  * a species is `ok` only when every listed assembly was fetched successfully. One failure
    makes it `partial`, which is not success and is not silently averaged into the total;
  * nothing is coerced. There is no `or 0` anywhere in this file.

RESUMABLE. One JSON plus one gzipped FASTA per species, so a rate-limit interruption costs
minutes rather than the job. A re-run skips species whose status is terminal (`ok` or
`no_complete_genomes`) and RETRIES every other status, so failures heal on the next pass without
a separate flag.

QC (protocol section 6.4) is recorded per sequence and NOTHING IS DROPPED. Amplification and
read-layout failures are first-class values in this project; a sequence failing a QC screen is
flagged, kept, and counted separately. A screen that silently removes its failures cannot be
audited.
"""
import csv, glob, gzip, hashlib, io, json, os, re, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
CACHE = os.path.join(HERE, "extract")
API = "https://api.ncbi.nlm.nih.gov/datasets/v2alpha/genome/taxon"
FTP = "https://ftp.ncbi.nlm.nih.gov/genomes/all"
LEVEL = "complete_genome"
RETRIEVED = time.strftime("%Y-%m-%d")
TAXVER = "NCBI taxonomy retrieved 2026-11-24 (DECISIONS.md D44)"
PAUSE_API = 0.36          # Datasets API, no key: stay under 3 requests a second
PAUSE_FTP = 0.08
TERMINAL = ("ok", "no_complete_genomes")

# Protocol section 6.4. Recorded, never applied as a filter.
QC_MIN, QC_MAX = 1200, 1800
CONCRETE = set("ACGT")


def curl(url, binary=False, tries=4, timeout="60"):
    """Returns (payload, error). A failure is an error string, never an empty payload."""
    for attempt in range(tries):
        r = subprocess.run(["curl", "-sL", "--max-time", timeout, url],
                           capture_output=not binary, stdout=subprocess.PIPE if binary else None,
                           text=not binary)
        if r.returncode == 0:
            out = r.stdout
            if out:
                return out, ""
            return None, "empty response"
        time.sleep(1.5 * (attempt + 1))
    return None, "curl failed after %d attempts" % tries


def api_json(url):
    raw, err = curl(url)
    if err:
        return None, err
    try:
        d = json.loads(raw)
    except Exception as e:
        return None, "unparseable JSON: %s" % e
    # The endpoint signals failure two ways. Checking only "errors" is what let a rejected
    # filter be recorded as a count of zero in the census.
    if d.get("errors"):
        return None, "; ".join(str(x) for x in d["errors"])
    if d.get("error") or d.get("code"):
        return None, "%s %s: %s" % (d.get("code"), d.get("error"), d.get("message"))
    return d, ""


def list_assemblies(taxid):
    """Every complete RefSeq assembly for one taxid. (list, declared_total, error)."""
    out, token, total = [], None, None
    while True:
        url = ("%s/%s/dataset_report?filters.assembly_source=refseq"
               "&filters.assembly_level=%s&page_size=100" % (API, taxid, LEVEL))
        if token:
            url += "&page_token=%s" % token
        d, err = api_json(url)
        time.sleep(PAUSE_API)
        if err:
            return out, total, err
        if not d:                      # a genuine zero comes back as an empty object
            return out, 0, ""
        if total is None:
            total = d.get("total_count")
            if total is None:
                return out, None, "response carried no total_count and was not empty"
        for r in d.get("reports", []):
            ai = r.get("assembly_info", {}) or {}
            out.append({
                "accession": r.get("accession"),
                "assembly_name": ai.get("assembly_name"),
                "assembly_level": ai.get("assembly_level"),
                "biosample": (ai.get("biosample") or {}).get("accession"),
                "submission_date": ai.get("submission_date"),
            })
        token = d.get("next_page_token")
        if not token:
            break
    return out, total, ""


def ftp_dir(accession, assembly_name):
    """RefSeq's path is derivable from the accession, so no per-assembly esearch is needed.

    NCBI sanitises the assembly name in the directory, replacing anything outside
    [A-Za-z0-9_.-] with an underscore. Handling only spaces was a defect: 45 of the first run's
    49 assembly failures were names containing `#`, which also truncates a URL at the fragment,
    so the request went to a parent path and came back as a 404 HTML page. Verified against
    esummary's `ftppath_refseq` for GCF_900693025.1, assembly name `19341_2#86-2`, whose
    directory is `GCF_900693025.1_19341_2_86-2`.
    """
    if not accession or not assembly_name:
        return None
    pre, num = accession.split("_", 1)
    digits = num.split(".")[0]
    if len(digits) != 9 or not digits.isdigit():
        return None
    # Sanitise, then COLLAPSE RUNS of underscores. Both steps are needed and both were
    # verified against esummary's ftppath_refseq: '19341_2#86-2' becomes '19341_2_86-2' (the
    # substitution) and 'ATCC_25922__202309' becomes 'ATCC_25922_202309' (the collapse). The
    # collapse was the last 4 of the first run's 49 assembly failures.
    safe = re.sub(r"_+", "_", re.sub(r"[^A-Za-z0-9_.\-]", "_", assembly_name))
    stem = "%s_%s" % (accession, safe)
    return "%s/%s/%s/%s/%s/%s" % (FTP, pre, digits[0:3], digits[3:6], digits[6:9], stem)


def parse_16s(raw):
    """16S records from an rna_from_genomic FASTA. Returns (records, error)."""
    try:
        txt = gzip.decompress(raw).decode("utf-8", "replace")
    except Exception as e:
        return None, "could not decompress: %s" % e
    recs, hdr, buf = [], None, []

    def flush():
        if hdr is not None and "16S ribosomal RNA" in hdr:
            seq = "".join(buf).upper()
            recs.append({"header": hdr, "seq": seq})

    for line in io.StringIO(txt):
        line = line.rstrip()
        if line.startswith(">"):
            flush()
            hdr, buf = line[1:], []
        elif hdr is not None:
            buf.append(line)
    flush()
    return recs, ""


def qc(seq):
    """Protocol 6.4, recorded per sequence. Flags, not a filter."""
    n = len(seq)
    amb = sorted({c for c in seq} - CONCRETE)
    return {
        "length": n,
        "length_in_range": QC_MIN <= n <= QC_MAX,
        "ambiguous_bases": "".join(amb),
        "no_ambiguous_bases": not amb,
        "passes_6_4": (QC_MIN <= n <= QC_MAX) and not amb,
    }


def field(header, key):
    tag = "[%s=" % key
    i = header.find(tag)
    if i < 0:
        return None
    j = header.find("]", i)
    return header[i + len(tag):j] if j > i else None


def fetch_one(a, row, rec):
    """Fetch and parse one assembly's rRNA features. Returns (assembly_entry, sequences).

    Factored out of do_species() so heal() can re-fetch a single failed assembly rather than a
    whole species. `rec` is read for taxid and name only; the caller owns the counters.
    """
    taxid = rec["taxid"]
    base = ftp_dir(a.get("accession"), a.get("assembly_name"))
    ent = {k: a.get(k) for k in ("accession", "assembly_name", "assembly_level", "biosample",
                                 "submission_date")}
    ent["source"] = "RefSeq"
    ent["retrieval_date"] = RETRIEVED
    if base is None:
        ent["status"] = "path_not_derivable"
        return ent, []
    url = "%s/%s_rna_from_genomic.fna.gz" % (base, os.path.basename(base))
    raw, ferr = curl(url, binary=True)
    time.sleep(PAUSE_FTP)
    if ferr:
        ent["status"] = "fetch_failed"
        ent["error"] = ferr
        ent["url"] = url
        return ent, []
    if raw[:1] in (b"<", b"{"):
        # an HTML or XML error page, not a gzip. A distinct fact from a corrupt archive: the
        # file is absent at the path that was requested.
        ent["status"] = "rna_file_absent"
        ent["error"] = "server returned a non-gzip body (%r...)" % raw[:12]
        ent["url"] = url
        return ent, []
    recs, perr = parse_16s(raw)
    if perr:
        ent["status"] = "unparseable"
        ent["error"] = perr
        ent["url"] = url
        return ent, []
    ent["n_16s"] = len(recs)
    # Zero 16S in a successfully fetched and parsed file is its own value, distinct from a fetch
    # that did not happen. Some RefSeq assemblies carry no rRNA annotation at all.
    ent["status"] = "ok" if recs else "no_16s_annotated"
    seqs = []
    for k, r in enumerate(recs, 1):
        q = qc(r["seq"])
        seqs.append({
            "taxid": taxid, "label": row["label"], "ncbi_name": row["ncbi_name"],
            "accession": a["accession"], "assembly_name": a.get("assembly_name"),
            "biosample": a.get("biosample"), "assembly_level": a.get("assembly_level"),
            "copy_index": k, "locus_tag": field(r["header"], "locus_tag"),
            "location": field(r["header"], "location"),
            "db_xref": field(r["header"], "db_xref"),
            "length": q["length"], "seq_md5": hashlib.md5(r["seq"].encode()).hexdigest(),
            "qc": q, "seq": r["seq"],
        })
    return ent, seqs


def do_species(row):
    taxid = row["ncbi_taxid"]
    rec = {
        "label": row["label"], "taxid": taxid, "ncbi_name": row["ncbi_name"],
        "habitats": row["habitats"], "retrieved": RETRIEVED,
        "taxonomy_version": TAXVER,
        "route": "RefSeq annotated rRNA features, *_rna_from_genomic.fna.gz (D63)",
        "assembly_level_filter": LEVEL,
        "status": None, "status_detail": "",
        "n_assemblies_declared": None, "n_assemblies_listed": 0,
        "n_assemblies_ok": 0, "n_assemblies_failed": 0,
        "n_16s": 0, "n_16s_passing_6_4": 0,
        "assemblies": [],
    }
    asms, total, err = list_assemblies(taxid)
    rec["n_assemblies_declared"] = total
    rec["n_assemblies_listed"] = len(asms)
    if err:
        rec["status"] = "assembly_list_failed"
        rec["status_detail"] = err
        return rec, []
    if total == 0 and not asms:
        # A MEASUREMENT. 174 of 483 species sit here and none of them is a failure.
        rec["status"] = "no_complete_genomes"
        rec["status_detail"] = "the query succeeded and returned no complete RefSeq genome"
        return rec, []
    if total is not None and len(asms) != total:
        rec["status"] = "assembly_list_incomplete"
        rec["status_detail"] = "listed %d of %d declared assemblies" % (len(asms), total)
        return rec, []

    seqs = []
    for a in asms:
        ent, got = fetch_one(a, row, rec)
        if ent["status"] in ("ok", "no_16s_annotated"):
            rec["n_assemblies_ok"] += 1
            seqs.extend(got)
        else:
            rec["n_assemblies_failed"] += 1
        rec["assemblies"].append(ent)

    rec["n_16s"] = len(seqs)
    rec["n_16s_passing_6_4"] = sum(1 for s in seqs if s["qc"]["passes_6_4"])
    if rec["n_assemblies_failed"]:
        rec["status"] = "partial"
        rec["status_detail"] = ("%d of %d assemblies failed; counts below are a FLOOR, not a "
                                "measurement" % (rec["n_assemblies_failed"], len(asms)))
    elif not seqs:
        rec["status"] = "no_16s_annotated"
        rec["status_detail"] = ("every assembly fetched and parsed, none carries a 16S rRNA "
                                "annotation")
    else:
        rec["status"] = "ok"
    return rec, seqs


def heal():
    """Re-fetch only the failed assemblies of species whose status is not terminal.

    A species-level retry would re-fetch every assembly it already has - 5,597 for Escherichia
    coli to repair 40 - so this reuses the cached sequences for assemblies that succeeded and
    touches only the ones that did not. The per-species status is then recomputed from scratch,
    so a species only becomes `ok` when nothing is outstanding.
    """
    paths = sorted(glob.glob(os.path.join(CACHE, "extract_*.json")))
    todo = []
    for p in paths:
        r = json.load(open(p))
        if r.get("status") not in TERMINAL:
            todo.append((p, r))
    print("%d species to heal" % len(todo), flush=True)
    for p, rec in todo:
        taxid = rec["taxid"]
        mp = os.path.join(CACHE, "meta_%s.json" % taxid)
        fp = os.path.join(CACHE, "seq_%s.fna.gz" % taxid)
        meta = json.load(open(mp)) if os.path.exists(mp) else []
        fasta = {}
        if os.path.exists(fp):
            hdr, buf = None, []
            with gzip.open(fp, "rt") as fh:
                for line in fh:
                    line = line.rstrip()
                    if line.startswith(">"):
                        if hdr:
                            fasta[hdr] = "".join(buf)
                        hdr, buf = line[1:], []
                    elif hdr:
                        buf.append(line)
            if hdr:
                fasta[hdr] = "".join(buf)

        def key(m):
            return "%s|%s|copy%d|%s|len%d" % (m["taxid"], m["accession"], m["copy_index"],
                                              m["seq_md5"][:8], m["length"])

        keep = [dict(m, seq=fasta.get(key(m))) for m in meta if fasta.get(key(m)) is not None]
        row = {"label": rec["label"], "ncbi_taxid": taxid, "ncbi_name": rec["ncbi_name"],
               "habitats": rec["habitats"]}
        redo = [a for a in rec.get("assemblies", []) if a.get("status") not in
                ("ok", "no_16s_annotated")]
        print("  %-9s %-30s reusing %d seqs, re-fetching %d of %d assemblies"
              % (taxid, rec["ncbi_name"][:30], len(keep), len(redo),
                 len(rec.get("assemblies", []))), flush=True)
        fixed, still = [], 0
        for a in redo:
            ent, seqs = fetch_one(a, row, rec)
            if ent["status"] in ("ok", "no_16s_annotated"):
                fixed.extend(seqs)
            else:
                still += 1
            for i, old in enumerate(rec["assemblies"]):
                if old.get("accession") == a.get("accession"):
                    rec["assemblies"][i] = ent
                    break
        seqs = keep + fixed
        rec["n_assemblies_ok"] = sum(1 for a in rec["assemblies"]
                                     if a.get("status") in ("ok", "no_16s_annotated"))
        rec["n_assemblies_failed"] = sum(1 for a in rec["assemblies"]
                                         if a.get("status") not in ("ok", "no_16s_annotated"))
        rec["n_16s"] = len(seqs)
        rec["n_16s_passing_6_4"] = sum(1 for s in seqs if s["qc"]["passes_6_4"])
        rec["healed"] = RETRIEVED
        if rec["n_assemblies_failed"]:
            rec["status"] = "partial"
            rec["status_detail"] = ("%d of %d assemblies failed; counts below are a FLOOR, not a "
                                    "measurement" % (rec["n_assemblies_failed"],
                                                     len(rec["assemblies"])))
        elif not seqs:
            rec["status"] = "no_16s_annotated"
            rec["status_detail"] = ("every assembly fetched and parsed, none carries a 16S rRNA "
                                    "annotation")
        else:
            rec["status"] = "ok"
            rec["status_detail"] = ""
        if seqs:
            with gzip.open(fp, "wt") as fh:
                for s in seqs:
                    fh.write(">%s|%s|copy%d|%s|len%d\n%s\n" % (
                        s["taxid"], s["accession"], s["copy_index"], s["seq_md5"][:8],
                        s["length"], s["seq"]))
            with open(mp, "w") as fh:
                json.dump([{k: v for k, v in s.items() if k != "seq"} for s in seqs],
                          fh, indent=1, sort_keys=True)
        with open(p, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)
        print("    -> %s (%d still failing, %d sequences)"
              % (rec["status"], still, rec["n_16s"]), flush=True)
    print("done", flush=True)
    return 0


def main(argv):
    os.makedirs(CACHE, exist_ok=True)
    rows = [r for r in csv.DictReader(open(CROSSWALK), delimiter="\t") if r["ncbi_taxid"]]
    seen, todo = set(), []
    for r in sorted(rows, key=lambda x: x["label"]):
        if r["ncbi_taxid"] in seen:
            continue                      # 485 labels resolve to 483 taxids (Q22)
        seen.add(r["ncbi_taxid"])
        todo.append(r)
    print("%d distinct taxids from %d labels" % (len(todo), len(rows)), flush=True)

    done = retried = 0
    for i, r in enumerate(todo, 1):
        jp = os.path.join(CACHE, "extract_%s.json" % r["ncbi_taxid"])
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
                    fh.write(">%s|%s|copy%d|%s|len%d\n%s\n" % (
                        s["taxid"], s["accession"], s["copy_index"], s["seq_md5"][:8],
                        s["length"], s["seq"]))
            rec["sequence_file"] = os.path.basename(fp)
            mp = os.path.join(CACHE, "meta_%s.json" % r["ncbi_taxid"])
            with open(mp, "w") as fh:
                json.dump([{k: v for k, v in s.items() if k != "seq"} for s in seqs],
                          fh, indent=1, sort_keys=True)
            rec["metadata_file"] = os.path.basename(mp)
        with open(jp, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)
        print("  %4d/%d  %-11s %-22s asm=%s 16S=%d  %s" % (
            i, len(todo), r["ncbi_taxid"], r["ncbi_name"][:22],
            rec["n_assemblies_listed"], rec["n_16s"], rec["status"]), flush=True)

    print("done. %d already terminal, %d retried this pass" % (done, retried), flush=True)
    return 0


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "heal":
        sys.exit(heal())
    sys.exit(main(sys.argv))
