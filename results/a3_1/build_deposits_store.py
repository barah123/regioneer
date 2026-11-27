"""Build the deposits_16s reference store from results/a3_1/deposits/.

Mirrors build_manifest.py's design decisions exactly, on the standalone-deposit extraction
rather than the genome-feature one:

  * provenance_tier is "B" (protocol section 6.1: curated full-length 16S references), not "A".
    reference_store()'s declared unit is one (panel label, 16S copy) pair, same as A3.1's store,
    matching manifest_summary.json's own language rather than reference_store()'s current
    unit="16S copy" attribute string (Q28's underlying unit mismatch is not fixed here, since
    fixing it is Q28's decision, not this script's).
  * Protocol section 6.4's QC screen is applied HERE, at the store boundary, not in the
    extraction - extract_deposits.py keeps every record and flags it, the store admits only
    what passes, every exclusion is written to qc_excluded_deposits.tsv naming the flag.
  * A shared taxid's sequences are emitted under BOTH panel labels, for the identical reason
    D65 and build_manifest.py already establish: under one label only, the other has no
    reference and panels_validate() refuses the whole panel before the engine is ever asked.
  * PDB records were already excluded in extract_deposits.py itself, with a reason, and do not
    reach this script at all - they never had an isolate_group or a biological isolate behind
    them, which is a different kind of exclusion than failing a length or ambiguous-base screen.
"""
import csv, glob, gzip, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "deposits")
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
STORE = os.path.join(HERE, "deposits_store.tsv.gz")
EXCLUDED = os.path.join(HERE, "deposits_exclusion_log.tsv")
QC_EXCLUDED = os.path.join(HERE, "qc_excluded_deposits.tsv")
SUMMARY = os.path.join(HERE, "deposits_store_summary.json")

STORE_COLS = ["species", "isolate_group", "genome", "seq", "coords", "strand", "copy_id",
              "provenance_tier", "source", "retrieval_date", "sequence_checksum",
              "taxonomy_version"]


def labels_by_taxid():
    out = {}
    for r in csv.DictReader(open(CROSSWALK), delimiter="\t"):
        if r["ncbi_taxid"]:
            out.setdefault(r["ncbi_taxid"], []).append(r["label"])
    return out


def main():
    by_taxid = labels_by_taxid()
    recs = {}
    for p in sorted(glob.glob(os.path.join(CACHE, "deposit_*.json"))):
        r = json.load(open(p))
        recs[r["taxid"]] = r
    outstanding = sorted(set(by_taxid) - set(recs))
    partial = bool(outstanding)
    print("%d of %d taxids cached; %d outstanding%s"
          % (len(recs), len(by_taxid), len(outstanding),
             "  -> OUTPUT IS PARTIAL" if partial else ""), flush=True)

    store_rows, excl_rows, qc_rows = [], [], []
    for taxid, r in sorted(recs.items()):
        labels = sorted(by_taxid.get(taxid, [r.get("label")]))
        status = r.get("status")
        if status != "ok":
            excl_rows.append({
                "taxid": taxid, "ncbi_name": r.get("ncbi_name", ""),
                "panel_labels": ";".join(labels), "habitats": r.get("habitats", ""),
                "status": status, "status_detail": r.get("status_detail", ""),
                "n_declared": r.get("n_declared"), "n_seq_found": r.get("n_seq"),
                "counts_are": ("a measurement" if status == "no_deposits"
                               else "a floor, not a measurement" if status == "partial"
                               else "not a measurement"),
            })
            continue

        fp = os.path.join(CACHE, "seq_%s.fna.gz" % taxid)
        seq_by_key = {}
        if os.path.exists(fp):
            hdr, buf = None, []
            with gzip.open(fp, "rt") as fh:
                for line in fh:
                    line = line.rstrip()
                    if line.startswith(">"):
                        if hdr:
                            seq_by_key[hdr] = "".join(buf)
                        hdr, buf = line[1:], []
                    elif hdr:
                        buf.append(line)
            if hdr:
                seq_by_key[hdr] = "".join(buf)

        for rr in r.get("records", []):
            if rr.get("excluded"):
                continue   # the pdb exclusions from extract_deposits.py itself
            strand = rr.get("strand")
            if strand not in ("+", "-"):
                # fix_orientation.py has not run, or could not resolve this record's own
                # GenBank feature location. Excluded rather than stored as a guess: an
                # unoriented sequence is exactly the false-negative risk this whole pass exists
                # to remove, and storing "unknown" is what reference_store() already refuses.
                qc_rows.append({
                    "taxid": taxid, "panel_labels": ";".join(labels),
                    "ncbi_name": r.get("ncbi_name", ""), "accession": rr["accession"],
                    "checksum": rr.get("seq_md5", ""), "length": rr.get("length"),
                    "length_in_range": None, "ambiguous_bases": "", "no_ambiguous_bases": None,
                    "screen": "orientation unresolved (fix_orientation.py)",
                })
                continue
            key = "%s|%s|%s|len%d" % (taxid, rr["accession"], rr["seq_md5"][:8], rr["length"])
            seq = seq_by_key.get(key)
            if seq is None:
                continue
            if strand == "-":
                # fix_orientation.py already reverse-complemented and re-wrote the cached FASTA
                # in place when it flipped a record, so `seq` read from disk here is ALREADY
                # the corrected, sense-oriented sequence. strand is recorded as the feature's
                # ORIGINAL orientation (provenance), matching what A3.1 means by strand for
                # genome-derived features - not an instruction to flip seq again.
                pass
            q = rr["qc"]
            passes = (1200 <= rr["length"] <= 1800) and q.get("no_ambiguous_bases", False)
            if not passes:
                qc_rows.append({
                    "taxid": taxid, "panel_labels": ";".join(labels),
                    "ncbi_name": r.get("ncbi_name", ""), "accession": rr["accession"],
                    "checksum": rr["seq_md5"], "length": rr["length"],
                    "length_in_range": 1200 <= rr["length"] <= 1800,
                    "ambiguous_bases": q.get("ambiguous_bases", ""),
                    "no_ambiguous_bases": q.get("no_ambiguous_bases", False),
                    "screen": "protocol section 6.4 (length and ambiguous-base dimensions only; "
                              "orientation and chimera not evaluated, Q23)",
                })
                continue
            for lab in labels:
                store_rows.append({
                    "species": lab, "isolate_group": rr["isolate_group"],
                    "genome": rr["accession"], "seq": seq, "coords": "", "strand": strand,
                    "copy_id": rr["accession"], "provenance_tier": "B", "source": "GenBank/NCBI nuccore",
                    "retrieval_date": r.get("retrieved", ""), "sequence_checksum": rr["seq_md5"],
                    "taxonomy_version": r.get("taxonomy_version", ""),
                })

    with open(EXCLUDED, "w", newline="") as fh:
        cols = ["taxid", "ncbi_name", "panel_labels", "habitats", "status", "status_detail",
                "n_declared", "n_seq_found", "counts_are"]
        w = csv.DictWriter(fh, cols, delimiter="\t", extrasaction="ignore")
        w.writeheader(); w.writerows(excl_rows)
    with open(QC_EXCLUDED, "w", newline="") as fh:
        cols = ["taxid", "panel_labels", "ncbi_name", "accession", "checksum", "length",
                "length_in_range", "ambiguous_bases", "no_ambiguous_bases", "screen"]
        w = csv.DictWriter(fh, cols, delimiter="\t", extrasaction="ignore")
        w.writeheader(); w.writerows(qc_rows)
    with gzip.open(STORE, "wt", newline="") as fh:
        w = csv.DictWriter(fh, STORE_COLS, delimiter="\t", extrasaction="ignore")
        w.writeheader(); w.writerows(store_rows)

    labels_in_store = sorted({r["species"] for r in store_rows})
    summ = {
        "generated": __import__("time").strftime("%Y-%m-%dT%H:%M:%S"),
        "partial": partial,
        "n_taxids_cached": len(recs), "n_taxids_expected": len(by_taxid),
        "n_store_rows": len(store_rows), "n_panel_labels_with_reference": len(labels_in_store),
        "n_excluded_species": len(excl_rows), "n_qc_excluded_records": len(qc_rows),
        "unit": {"store": "one (panel label, 16S deposit) pair"},
    }
    with open(SUMMARY, "w") as fh:
        json.dump(summ, fh, indent=1, sort_keys=True)

    print("store rows: %d over %d panel labels" % (len(store_rows), len(labels_in_store)))
    print("excluded species: %d  |  qc-excluded records: %d" % (len(excl_rows), len(qc_rows)))
    if partial:
        print("PARTIAL: %d taxids not yet cached." % len(outstanding))
    return 0


if __name__ == "__main__":
    sys.exit(main())
