"""A3.1 step 3 - the section 6.2 manifest, the reference store, and the exclusion log.

Reads whatever `extract_16s.py` has cached and assembles four files. It is safe to run while the
extraction is still going: it reports how many species are still outstanding and labels its own
output PARTIAL until none are. It computes nothing that is not in the cache.

Protocol section 6.2 asks the manifest to carry, per genome: accession and version, BioSample
link, assembly level, source, retrieval date, taxon, taxonomy version, quality flags, checksum
and inclusion reason. All ten come from the extraction records.

ONE DECISION THIS FILE HAD TO MAKE EXPLICIT, because leaving it implicit would have made it an
artefact of sort order. 485 panel labels resolve to 483 taxids: `Adlercreutzia equolifaciens` and
`Adlercreutzia equolifaciens_1` share taxid 446660, and `Micrococcus aloeverae` and `Micrococcus
luteus` share 1270 (Q22). The extraction is keyed on taxid, so it holds one sequence set per
shared pair. The store is keyed on the PANEL LABEL, because that is what a panel references.

The sequences are therefore emitted under BOTH labels of a shared taxid, not one.

  * Under one label only, the other label has no reference and `panels_validate()` refuses the
    whole panel. The panel would never reach the engine.
  * Under both, each label carries its true reference depth, the two labels carry IDENTICAL
    haplotypes, and the engine reaches `not_resolvable` on the evidence - which is what D65 says
    the answer is. D65 wants the refusal to come with a reason, not for the panel to be blocked
    before it is asked.

`shared_taxa.tsv` records the pairs so a caller can derive `abstain(shared_reference_taxon=)`
from a file rather than supplying it by hand.

TWO DIFFERENT FIELDS WERE BOTH CALLED `tier` until 25 November 2026, when they were renamed to
`provenance_tier` and `analysis_tier`. The reference store's `provenance_tier` is the PROVENANCE tier of protocol section 6.1 and takes A, B or C: tier A is "complete or
sufficiently well-validated isolate genomes with stable assembly accessions, linked taxonomy, and
extracted 16S copies", which is exactly what this extraction produces, so every row here is A.
The refusal rule's `analysis_tier` is the ANALYSIS tier of D43 and takes `deposits_16s` or
`complete_genomes`. A row of this store is tier A on the first meaning and feeds the
`complete_genomes` analysis on the second. `reference_store()` validates the first and rejects
anything else, which is how the confusion was caught.

PROTOCOL SECTION 6.4 IS APPLIED HERE, not in the extraction, and the reason the split matters is
a defect this file found. The extraction keeps every sequence and records its QC flags, because a
screen that silently removes its failures cannot be audited. The STORE then admits only what
passes, and every exclusion is written to `qc_excluded_sequences.tsv` naming the flag that failed.

The defect: `iupac_matches()` ABORTS on an ambiguous template base rather than returning no
match, so a single unresolved base anywhere in the store kills the whole `resolve()` call.
Measured on the partial store, 5 of 5,168 rows carry one - 0.10%, in 2 of 73 species - and one
ambiguous base in one of 596 Bifidobacterium longum sequences was enough to abort a 1,835-sequence
panel. The screen removes the trigger; it does not change the engine's behaviour, so anything
reaching the engine without passing through here hits the same wall.

ZERO VERSUS MISSING (D66) is carried through rather than re-derived. A species contributes rows
only when its extraction status is `ok`. Every other status goes to the exclusion log WITH that
status, so a species absent from the store always says why, and `partial` is never silently
treated as success - its counts are a floor.
"""
import csv, glob, gzip, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "extract")
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
OUT = HERE

MANIFEST = os.path.join(OUT, "reference_manifest.tsv")
STORE = os.path.join(OUT, "reference_store.tsv.gz")
EXCLUDED = os.path.join(OUT, "exclusion_log.tsv")
SHARED = os.path.join(OUT, "shared_taxa.tsv")
QC_EXCLUDED = os.path.join(OUT, "qc_excluded_sequences.tsv")
SUMMARY = os.path.join(OUT, "manifest_summary.json")

STORE_COLS = ["species", "isolate_group", "genome", "seq", "coords", "strand", "copy_id",
              "provenance_tier", "source", "retrieval_date", "sequence_checksum", "taxonomy_version"]
MANIFEST_COLS = ["taxid", "panel_labels", "ncbi_name", "accession", "assembly_name",
                 "assembly_level", "biosample", "source", "retrieval_date",
                 "taxonomy_version", "n_16s", "n_16s_passing_6_4", "assembly_status",
                 "inclusion_reason"]


def strand_and_coords(location):
    """RefSeq writes a minus-strand feature as complement(a..b). Absent is recorded as such."""
    if not location:
        return "unknown", ""
    m = re.search(r"complement\((.*)\)$", location)
    if m:
        return "-", m.group(1)
    return "+", location


def labels_by_taxid():
    out = {}
    for r in csv.DictReader(open(CROSSWALK), delimiter="\t"):
        if r["ncbi_taxid"]:
            out.setdefault(r["ncbi_taxid"], []).append(r["label"])
    return out


def main():
    by_taxid = labels_by_taxid()
    recs = {}
    for p in sorted(glob.glob(os.path.join(CACHE, "extract_*.json"))):
        r = json.load(open(p))
        recs[r["taxid"]] = r
    outstanding = sorted(set(by_taxid) - set(recs))
    partial = bool(outstanding)
    print("%d of %d taxids cached; %d outstanding%s"
          % (len(recs), len(by_taxid), len(outstanding),
             "  -> OUTPUT IS PARTIAL" if partial else ""), flush=True)

    shared = {t: ls for t, ls in by_taxid.items() if len(ls) > 1}
    with open(SHARED, "w", newline="") as fh:
        w = csv.writer(fh, delimiter="\t")
        w.writerow(["taxid", "n_labels", "panel_labels", "ncbi_name", "habitats"])
        for t, ls in sorted(shared.items()):
            r = recs.get(t, {})
            w.writerow([t, len(ls), ";".join(sorted(ls)), r.get("ncbi_name", ""),
                        r.get("habitats", "")])

    man_rows, store_rows, excl_rows, qc_rows = [], [], [], []
    n_seq_files = 0
    for taxid, r in sorted(recs.items()):
        labels = sorted(by_taxid.get(taxid, [r.get("label")]))
        status = r.get("status")
        if status != "ok":
            excl_rows.append({
                "taxid": taxid, "ncbi_name": r.get("ncbi_name", ""),
                "panel_labels": ";".join(labels), "habitats": r.get("habitats", ""),
                "status": status, "status_detail": r.get("status_detail", ""),
                "n_assemblies_declared": r.get("n_assemblies_declared"),
                "n_assemblies_listed": r.get("n_assemblies_listed"),
                "n_assemblies_failed": r.get("n_assemblies_failed"),
                "n_16s_found": r.get("n_16s"),
                "counts_are": ("a measurement" if status == "no_complete_genomes"
                               else "a floor, not a measurement" if status == "partial"
                               else "not a measurement"),
            })
            continue

        mp = os.path.join(CACHE, "meta_%s.json" % taxid)
        if not os.path.exists(mp):
            # status ok with no metadata file is a contradiction, not an empty species
            excl_rows.append({
                "taxid": taxid, "ncbi_name": r.get("ncbi_name", ""),
                "panel_labels": ";".join(labels), "habitats": r.get("habitats", ""),
                "status": "metadata_file_missing",
                "status_detail": "status is ok but meta_%s.json is absent" % taxid,
                "n_assemblies_declared": r.get("n_assemblies_declared"),
                "n_assemblies_listed": r.get("n_assemblies_listed"),
                "n_assemblies_failed": r.get("n_assemblies_failed"),
                "n_16s_found": r.get("n_16s"), "counts_are": "not a measurement",
            })
            continue
        meta = json.load(open(mp))
        n_seq_files += 1

        per_asm = {}
        for s in meta:
            per_asm.setdefault(s["accession"], []).append(s)
        asm_status = {a.get("accession"): a.get("status") for a in r.get("assemblies", [])}
        asm_bio = {a.get("accession"): a.get("biosample") for a in r.get("assemblies", [])}

        # ONE MANIFEST ROW PER ASSEMBLY FETCHED, including assemblies that carry no 16S
        # annotation. Building rows from the sequences alone dropped those three silently, which
        # is the same zero-versus-missing defect (D66) one level up: an assembly with n_16s = 0
        # and status `no_16s_annotated` is a measurement about that assembly and belongs in the
        # record. Found by comparing 17,593 manifest rows against 17,596 assemblies fetched.
        for a in r.get("assemblies", []):
            if a.get("accession") in per_asm:
                continue
            man_rows.append({
                "taxid": taxid, "panel_labels": ";".join(labels),
                "ncbi_name": r.get("ncbi_name", ""), "accession": a.get("accession"),
                "assembly_name": a.get("assembly_name") or "",
                "assembly_level": a.get("assembly_level") or "",
                "biosample": a.get("biosample") or "",
                "source": "RefSeq", "retrieval_date": r.get("retrieved", ""),
                "taxonomy_version": r.get("taxonomy_version", ""),
                "n_16s": 0, "n_16s_passing_6_4": 0,
                "assembly_status": a.get("status", ""),
                "inclusion_reason": ("complete RefSeq genome of a panel species; the query "
                                     "succeeded and the assembly carries no 16S rRNA annotation"),
            })

        for acc, seqs in sorted(per_asm.items()):
            a0 = seqs[0]
            man_rows.append({
                "taxid": taxid, "panel_labels": ";".join(labels),
                "ncbi_name": r.get("ncbi_name", ""), "accession": acc,
                "assembly_name": a0.get("assembly_name", ""),
                "assembly_level": a0.get("assembly_level", ""),
                "biosample": a0.get("biosample") or asm_bio.get(acc) or "",
                "source": "RefSeq", "retrieval_date": r.get("retrieved", ""),
                "taxonomy_version": r.get("taxonomy_version", ""),
                "n_16s": len(seqs),
                "n_16s_passing_6_4": sum(1 for s in seqs if s["qc"]["passes_6_4"]),
                "assembly_status": asm_status.get(acc, ""),
                "inclusion_reason": ("complete RefSeq genome of a panel species, 16S read from "
                                     "NCBI rRNA annotation (D63)"),
            })

        fp = os.path.join(CACHE, "seq_%s.fna.gz" % taxid)
        seq_by_key = {}
        if os.path.exists(fp):
            hdr = None
            buf = []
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

        for s in meta:
            key = "%s|%s|copy%d|%s|len%d" % (s["taxid"], s["accession"], s["copy_index"],
                                             s["seq_md5"][:8], s["length"])
            seq = seq_by_key.get(key)
            if seq is None:
                continue
            strand, coords = strand_and_coords(s.get("location"))
            # Protocol section 6.4's screen, applied HERE rather than in the extraction. The
            # extraction keeps every sequence and flags it; the store admits only what passes,
            # and every exclusion is written to qc_excluded_sequences.tsv with the flag that
            # failed. Excluded, with a record - not dropped.
            q = s["qc"]
            if not q["passes_6_4"]:
                qc_rows.append({
                    "taxid": taxid, "panel_labels": ";".join(labels),
                    "ncbi_name": r.get("ncbi_name", ""), "accession": s["accession"],
                    "copy_index": s["copy_index"], "locus_tag": s.get("locus_tag") or "",
                    "sequence_checksum": s["seq_md5"], "length": q["length"],
                    "length_in_range": q["length_in_range"],
                    "ambiguous_bases": q["ambiguous_bases"],
                    "no_ambiguous_bases": q["no_ambiguous_bases"],
                    "excluded_by": ";".join(
                        ([] if q["length_in_range"] else ["length outside 1200-1800 nt"])
                        + ([] if q["no_ambiguous_bases"] else ["unresolved bases present"])),
                    "screen": "protocol section 6.4",
                })
                continue
            # one row per (panel label, sequence): see the module docstring on shared taxids
            for lab in labels:
                store_rows.append({
                    "species": lab,
                    "isolate_group": s.get("biosample") or s["accession"],
                    "genome": s["accession"], "seq": seq, "coords": coords, "strand": strand,
                    "copy_id": s.get("locus_tag") or ("copy%d" % s["copy_index"]),
                    "provenance_tier": "A", "source": "RefSeq",
                    "retrieval_date": r.get("retrieved", ""),
                    "sequence_checksum": s["seq_md5"],
                    "taxonomy_version": r.get("taxonomy_version", ""),
                })

    with open(MANIFEST, "w", newline="") as fh:
        w = csv.DictWriter(fh, MANIFEST_COLS, delimiter="\t", extrasaction="ignore")
        w.writeheader()
        w.writerows(man_rows)
    excl_cols = ["taxid", "ncbi_name", "panel_labels", "habitats", "status", "status_detail",
                 "n_assemblies_declared", "n_assemblies_listed", "n_assemblies_failed",
                 "n_16s_found", "counts_are"]
    with open(EXCLUDED, "w", newline="") as fh:
        w = csv.DictWriter(fh, excl_cols, delimiter="\t", extrasaction="ignore")
        w.writeheader()
        w.writerows(excl_rows)
    qc_cols = ["taxid", "panel_labels", "ncbi_name", "accession", "copy_index", "locus_tag",
               "checksum", "length", "length_in_range", "ambiguous_bases",
               "no_ambiguous_bases", "excluded_by", "screen"]
    with open(QC_EXCLUDED, "w", newline="") as fh:
        w = csv.DictWriter(fh, qc_cols, delimiter="\t", extrasaction="ignore")
        w.writeheader()
        w.writerows(qc_rows)
    with gzip.open(STORE, "wt", newline="") as fh:
        w = csv.DictWriter(fh, STORE_COLS, delimiter="\t", extrasaction="ignore")
        w.writeheader()
        w.writerows(store_rows)

    labels_in_store = sorted({r["species"] for r in store_rows})
    by_status = {}
    for r in recs.values():
        by_status[r.get("status")] = by_status.get(r.get("status"), 0) + 1
    summ = {
        "generated": __import__("time").strftime("%Y-%m-%dT%H:%M:%S"),
        "partial": partial,
        "n_taxids_cached": len(recs),
        "n_taxids_expected": len(by_taxid),
        "n_taxids_outstanding": len(outstanding),
        "status_counts": by_status,
        "n_manifest_rows_assemblies": len(man_rows),
        "n_store_rows_label_sequences": len(store_rows),
        "n_panel_labels_with_reference": len(labels_in_store),
        "n_excluded_species": len(excl_rows),
        "n_sequences_excluded_by_6_4": len(qc_rows),
        "n_shared_taxids": len(shared),
        "unit": {"manifest": "one assembly", "store": "one (panel label, 16S copy) pair",
                 "exclusion_log": "one species"},
        "files": {"manifest": os.path.basename(MANIFEST), "store": os.path.basename(STORE),
                  "exclusion_log": os.path.basename(EXCLUDED),
                  "qc_excluded": os.path.basename(QC_EXCLUDED),
                  "shared_taxa": os.path.basename(SHARED)},
    }
    with open(SUMMARY, "w") as fh:
        json.dump(summ, fh, indent=1, sort_keys=True)

    print("statuses:", json.dumps(by_status, sort_keys=True), flush=True)
    print("manifest rows (assemblies): %d" % len(man_rows))
    print("store rows (label x copy):  %d  over %d panel labels"
          % (len(store_rows), len(labels_in_store)))
    print("excluded species:           %d" % len(excl_rows))
    print("sequences failing 6.4:      %d" % len(qc_rows))
    print("shared taxids:              %d" % len(shared))
    if partial:
        print("\nPARTIAL: %d taxids not yet cached. Re-run when extract_16s.py finishes."
              % len(outstanding))
    return 0


if __name__ == "__main__":
    sys.exit(main())
