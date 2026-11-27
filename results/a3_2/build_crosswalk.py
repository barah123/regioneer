"""A3.2 step 2 - build the taxonomy crosswalk from the cached NCBI records.

Output: `results/taxonomy_crosswalk.tsv`, one row per habitat panel species, carrying both
declared taxonomy versions (D44), the current NCBI circumscription, the prior circumscriptions
D46's union rule needs, the eHOMD v4.2 mapping where one exists, and a flag column.

This script FLAGS and does not RESOLVE. A3's forbidden clause: "Do not resolve a taxonomy
disagreement in whichever direction improves any downstream number. Record both labels and flag
the conflict." Every disagreement therefore appears as a flag with both labels present, and
every label that could not be resolved stays in the table with a flag rather than being dropped.

Prior genera are emitted in THREE separate columns, by the NCBI name class they came from,
because the classes do not mean the same thing and merging them would decide something:

  prior_genus_synonym   from <Synonym> and <EquivalentName>. These are prior names for THIS
                        organism, which is what D46 means by a prior circumscription.
                        Phocaeicola vulgatus carries "Bacteroides vulgatus Eggerth and Gagnon
                        1933 (Approved Lists 1980)" here.
  prior_genus_name      from <Name>/DispName. Contains real authority-bearing binomials, but
                        also strain designations and culture-collection codes, so it is parsed
                        conservatively and kept apart.
  prior_genus_includes  from <Includes>. These are OTHER taxa absorbed into this one, not prior
                        names for it. Achromobacter xylosoxidans lists "Flavobacterium sp. 650"
                        here. Treating this as a prior circumscription would add Flavobacterium
                        to Achromobacter panels, which is not what D46 describes.

Which classes D46's union rule reads is the project lead's decision, not this script's. The
report measures what each scope would change and records the options.
"""
import csv, glob, json, os, re, sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
PANELS = os.path.join(HERE, "..", "..", "habitat_panels")
EHOMD = os.path.join(HERE, "..", "oral_ehomd_mapping.csv")

MP_VERSION = "MetaPhlAn via curatedMetagenomicData 3.20.0"
EHOMD_VERSION = "eHOMD v4.2"

COLUMNS = [
    "label", "habitats", "max_prevalence",
    "taxonomy_version_prevalence", "taxonomy_version_reference",
    "ncbi_retrieved", "ncbi_taxid", "ncbi_name", "ncbi_rank",
    "label_genus", "ncbi_genus", "ncbi_family",
    "prior_genus_synonym", "prior_genus_name", "prior_genus_includes",
    "ehomd_hmt_id", "ehomd_name", "ehomd_genus", "ehomd_taxid",
    "matched_query_form", "resolver", "n_ncbi_hits", "flags", "note",
]

# A binomial, optionally quoted, optionally prefixed Candidatus, followed by anything (authority,
# "subsp. x", a year). The epithet must be at least three lower-case letters, which rejects
# "sp.", "cf.", and culture-collection codes.
BINOMIAL = re.compile(r'^"?(?:Candidatus\s+)?([A-Z][a-z]{2,})"?\s+([a-z][a-z-]{2,})\b')
NOT_A_NAME = re.compile(r"^(strain|personal::|ATCC|CCUG|DSM|CIP|LMG|JCM|NBRC|NCTC|NCIMB|"
                        r"KCTC|MTCC|HAMBI|BCCM|NRRL|IFO|IAM|AIP|CNCTC|LUH|NIPH|NCCB|NCAIM)\b",
                       re.IGNORECASE)
# MetaPhlAn labels that do not name a species NCBI can be expected to carry
# \b before "bacterium" matters: without it this matches inside Bifidobacterium and flags
# 7 ordinary binomials as ambiguous.
AMBIGUOUS_LABEL = re.compile(r"\bsp\.|oral taxon|CAG:|[\[\]]|_\d+$|\bbacterium\b")


def genera_from(strings, current_genus):
    """Prior genera implied by a list of alternative names. Empty if none differ."""
    out = []
    for s in strings:
        s = s.strip()
        if not s or NOT_A_NAME.match(s):
            continue
        m = BINOMIAL.match(s)
        if not m:
            continue
        g = m.group(1)
        if g != current_genus and g not in out:
            out.append(g)
    return sorted(out)


def load_cache():
    recs = []
    for f in sorted(glob.glob(os.path.join(HERE, "cache", "tax_*.json"))):
        recs.append(json.load(open(f)))
    return recs


def load_ehomd():
    m = {}
    if os.path.exists(EHOMD):
        for r in csv.DictReader(open(EHOMD)):
            m[r["query_species"]] = r
    return m


def rank_in_lineage(record, rank):
    for t in record.get("lineage_ranked", []):
        if t.get("rank") == rank:
            return t.get("name")
    return ""


def build_row(rec, ehomd):
    label = rec["label"]
    habs = rec.get("habitats") or []
    flags, note = [], []

    if AMBIGUOUS_LABEL.search(label):
        flags.append("label_not_a_plain_binomial")

    r = rec.get("record")
    if not r:
        flags.append("no_ncbi_record")
        if rec.get("fetch_error"):
            note.append(rec["fetch_error"])
        if rec.get("queries") and all((q.get("count") == 0) for q in rec["queries"]):
            flags.append("zero_hits_all_query_forms")
        ncbi = {k: "" for k in ("taxid", "scientific_name", "rank")}
        ncbi_genus = ncbi_family = ""
        pri_syn = pri_name = pri_inc = []
    else:
        ncbi = r
        ncbi_genus = rank_in_lineage(r, "genus")
        ncbi_family = rank_in_lineage(r, "family")
        if not ncbi_genus:
            # no genus rank in the lineage: unclassified or Candidatus placement
            ncbi_genus = (r.get("scientific_name") or "").split(" ")[0]
            flags.append("genus_not_a_lineage_rank")
        on = r.get("other_names") or {}
        pri_syn = genera_from(on.get("Synonym", []) + on.get("EquivalentName", []), ncbi_genus)
        pri_name = genera_from(on.get("Name", []), ncbi_genus)
        pri_inc = genera_from(on.get("Includes", []), ncbi_genus)
        if (r.get("rank") or "") != "species":
            flags.append("ncbi_rank_is_%s" % (r.get("rank") or "unknown"))
        if (r.get("scientific_name") or "") != label:
            flags.append("name_differs_from_metaphlan_label")

    label_genus = label.replace("[", "").replace("]", "").split(" ")[0]
    if ncbi_genus and ncbi_genus != label_genus:
        flags.append("genus_differs_from_metaphlan_label")

    if (rec.get("hit_count") or 0) > 1:
        flags.append("multiple_ncbi_hits")
    if rec.get("matched_form") and rec["matched_form"] != "exact":
        flags.append("matched_only_after_label_alteration")
    if rec.get("resolver") == "datasets_v2_taxonomy_name":
        # the label is a name NCBI's search index no longer carries, i.e. a retired name
        flags.append("label_is_a_retired_name_resolved_by_datasets_endpoint")

    e = ehomd.get(label, {})
    if e and ncbi_genus and e.get("ehomd_genus") and e["ehomd_genus"] != ncbi_genus:
        flags.append("ehomd_genus_differs_from_ncbi_genus")
    if e and ncbi.get("taxid") and e.get("ncbi_taxid") and e["ncbi_taxid"] != ncbi["taxid"]:
        flags.append("ehomd_taxid_differs_from_resolved_taxid")
    if any(h == "oral" for h, _ in habs) and not e:
        flags.append("oral_species_with_no_ehomd_mapping")

    return {
        "label": label,
        "habitats": ";".join(sorted(h for h, _ in habs)),
        "max_prevalence": "%.6f" % max([p for _, p in habs], default=0.0),
        "taxonomy_version_prevalence": MP_VERSION,
        "taxonomy_version_reference": "NCBI taxonomy retrieved %s" % rec.get("retrieved", ""),
        "ncbi_retrieved": rec.get("retrieved", ""),
        "ncbi_taxid": ncbi.get("taxid", ""),
        "ncbi_name": ncbi.get("scientific_name", ""),
        "ncbi_rank": ncbi.get("rank", ""),
        "label_genus": label_genus,
        "ncbi_genus": ncbi_genus,
        "ncbi_family": ncbi_family,
        "prior_genus_synonym": ";".join(pri_syn),
        "prior_genus_name": ";".join(pri_name),
        "prior_genus_includes": ";".join(pri_inc),
        "ehomd_hmt_id": e.get("hmt_id", ""),
        "ehomd_name": e.get("ehomd_name", ""),
        "ehomd_genus": e.get("ehomd_genus", ""),
        "ehomd_taxid": e.get("ncbi_taxid", ""),
        "matched_query_form": rec.get("matched_form") or "",
        "resolver": rec.get("resolver") or "",
        "n_ncbi_hits": rec.get("hit_count") if rec.get("hit_count") is not None else "",
        "flags": ";".join(flags),
        "note": "; ".join(note),
    }


# ---- what each union scope would change -------------------------------------------------------
# A measurement, not a recomputation of any coverage figure. D46 reports panel COUNTS (adult gut
# 74 -> 76, oral 137 -> 138); panel counts are what is compared here. Coverage percentages are
# not recomputed, because the scope D46 was measured under is not yet established.

SCOPES = {
    "current_naming_only": [],
    "synonym": ["prior_genus_synonym"],
    "synonym_plus_name": ["prior_genus_synonym", "prior_genus_name"],
    "all_three_classes": ["prior_genus_synonym", "prior_genus_name", "prior_genus_includes"],
}


def panel_counts(rows, cut=0.25):
    """Panels per habitat under each scope. A panel exists where a target has >=1 congener.

    The 0.25 prevalence cut and the first-token genus for current naming both reproduce
    `results/a1_5/panel_level2.py`, which is what D46's 'current naming' column was computed on.
    """
    by_label = {r["label"]: r for r in rows}
    hab = defaultdict(list)
    for f in sorted(glob.glob(os.path.join(PANELS, "*.tsv"))):
        for r in csv.DictReader(open(f), delimiter="\t"):
            if float(r["prevalence"]) >= cut:
                hab[r["habitat"]].append(r["species"])

    out = {}
    for scope, cols in SCOPES.items():
        per_hab = {}
        for h, sp in hab.items():
            gsets = {}
            for s in sp:
                row = by_label.get(s, {})
                # current naming is the MetaPhlAn label's first token, as panel_level2.py used
                g = {s.split(" ")[0]}
                if cols:
                    # a union scope is over BOTH declared versions, so the NCBI current genus
                    # joins the MetaPhlAn one before any prior genus is added
                    if row.get("ncbi_genus"):
                        g.add(row["ncbi_genus"])
                    for c in cols:
                        v = row.get(c, "")
                        if v:
                            g |= set(v.split(";"))
                gsets[s] = g
            n_panels, changed = 0, []
            for t in sp:
                nb = [s for s in sp if s != t and (gsets[s] & gsets[t])]
                if nb:
                    n_panels += 1
                    changed.append((t, len(nb)))
            per_hab[h] = {"n_panels": n_panels,
                          "median_neighbours": sorted(n for _, n in changed)[len(changed) // 2]
                          if changed else 0}
        out[scope] = per_hab
    return out, {h: len(s) for h, s in hab.items()}


def main():
    recs = load_cache()
    if not recs:
        print("no cached records; run fetch_taxonomy.py first", file=sys.stderr)
        return 1

    # A partial cache would produce a crosswalk that silently omits species, and the panel
    # counts below would be computed on a frame that is not the declared one.
    want = set()
    for f in sorted(glob.glob(os.path.join(PANELS, "*.tsv"))):
        for r in csv.DictReader(open(f), delimiter="\t"):
            want.add(r["species"])
    missing = want - {r["label"] for r in recs}
    if missing:
        print("cache covers %d of %d panel species; %d still to fetch (e.g. %s)" % (
            len(want) - len(missing), len(want), len(missing),
            ", ".join(sorted(missing)[:3])), file=sys.stderr)
        return 1

    ehomd = load_ehomd()
    rows = [build_row(r, ehomd) for r in recs]
    rows.sort(key=lambda r: r["label"])

    with open(OUT, "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=COLUMNS, delimiter="\t",
                           lineterminator="\n", extrasaction="raise")
        w.writeheader()
        w.writerows(rows)
    print("wrote %s: %d rows" % (os.path.relpath(OUT), len(rows)))

    # ---- summary to stdout; the report file quotes these ----
    flag_counts = defaultdict(int)
    for r in rows:
        for f in r["flags"].split(";"):
            if f:
                flag_counts[f] += 1
    print("\nflags (n rows out of %d):" % len(rows))
    for f, n in sorted(flag_counts.items(), key=lambda kv: -kv[1]):
        print("  %-48s %4d" % (f, n))

    print("\nprior genera found, by name class:")
    for c in ("prior_genus_synonym", "prior_genus_name", "prior_genus_includes"):
        n = sum(1 for r in rows if r[c])
        g = sorted({x for r in rows for x in r[c].split(";") if x})
        print("  %-22s %3d rows, %3d distinct genera" % (c, n, len(g)))

    counts, sizes = panel_counts(rows)
    print("\npanels per habitat at the 0.25 prevalence cut (species in habitat: %s)" %
          ", ".join("%s %d" % (h, n) for h, n in sorted(sizes.items())))
    habs = sorted(sizes)
    print("  %-22s %s" % ("scope", "".join("%14s" % h for h in habs)))
    for scope in SCOPES:
        print("  %-22s %s" % (scope, "".join(
            "%14d" % counts[scope][h]["n_panels"] for h in habs)))

    json.dump({"flags": dict(flag_counts), "panel_counts": counts, "habitat_sizes": sizes},
              open(os.path.join(HERE, "crosswalk_summary.json"), "w"), indent=1, sort_keys=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
