"""A3.2 step 4 - apply the family bound to D46's union, and measure it.

The bound (project lead, 24 Nov 2026, resolving Q18):

> Include a prior genus only when the prior and current genus sit in the same family under the
> declared taxonomy.

The stated principle: a genus split within a family is a phylogenetic refinement among organisms
that remain close relatives, which is the case where dropping the organism from the panel loses a
true confuser. A reassignment that crosses families corrects a historical error, and the two
organisms were never close.

Q19, same date: union the congener relations from eHOMD and NCBI rather than choosing between
them, subject to the same bound. The 14 source disagreements then need no adjudication.

Q20, same date: drop the two genus-level rows, and record what the oral one implies.

Nothing here is taken on trust. Every family comes from the genus's own record under D44's
declared NCBI version (`genus_cache/`, built by `resolve_genus_families.py`), eHOMD families come
from the Family column of the HOMD v4.2 table, and the retained and excluded sets are written out
in full so each one can be checked.

Two things are measured rather than chosen, because choosing them is not an agent decision:

  * Which NCBI name classes count as a prior genus. The bound is applied to the synonym class,
    then to synonym+name, then to all three. If the three disagree, the report says so.
  * Nomenclatural standing. The Approved Lists of Bacterial Names of 1 Jan 1980 are computed as
    the cross-check the project lead asked for, beside the family bound, not instead of it.
"""
import csv, glob, json, os, re, sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
PANELS = os.path.join(HERE, "..", "..", "habitat_panels")
HOMD = os.path.join(HERE, "..", "ehomd", "HOMD_taxon_table_v4.2.csv")
EHOMD_MAP = os.path.join(HERE, "..", "oral_ehomd_mapping.csv")
CUT = 0.25                       # the prevalence cut a1_5/panel_level2.py was run at

CLASSES = ("prior_genus_synonym", "prior_genus_name", "prior_genus_includes")

# Rows the project lead directed be dropped (Q20): genus-level entries in a species column.
# Excluded here rather than deleted from habitat_panels/, so the panel files stay the record of
# what the profiler emitted and the exclusion stays visible.
EXCLUDED_LABELS = {"genus:Enterobacter", "genus:Streptococcus"}

# The two pairs D46's measured table named by hand. Reproduced here only to show that the family
# bound derives them; the bound itself never consults this.
HAND_PAIRS = {"Phocaeicola": "Bacteroides", "Schaalia": "Actinomyces"}


def load_crosswalk():
    return {r["label"]: r for r in csv.DictReader(open(CROSSWALK), delimiter="\t")}


def load_genus_records():
    out = {}
    for f in sorted(glob.glob(os.path.join(HERE, "genus_cache", "genus_*.json"))):
        d = json.load(open(f))
        out[d["genus"]] = d
    return out


def load_ehomd_families():
    """eHOMD genus -> family, from the HOMD v4.2 table's own Family column."""
    gf = {}
    lines = open(HOMD, encoding="utf-8-sig").read().splitlines()
    hdr = lines[1].split("\t")                  # line 1 is a title banner, not a header
    gi, fi = hdr.index("Genus"), hdr.index("Family")
    for ln in lines[2:]:
        p = ln.split("\t")
        if len(p) > max(gi, fi) and p[gi]:
            gf.setdefault(p[gi], p[fi])
    return gf


# ---- nomenclatural standing, for the 1980 cross-check ------------------------------------------
# NCBI quotes names with no standing in nomenclature: `"Micrococcus gazogenes" Hall and Howitt
# 1925`. Names on the Approved Lists carry the marker: `Bacteroides vulgatus Eggerth and Gagnon
# 1933 (Approved Lists 1980)`.

def standing(strings, genus):
    """'approved_lists', 'post_1980', 'no_standing' or 'unknown' for one prior genus."""
    hits = [s for s in strings if re.match(r'^"?%s\s' % re.escape(genus), s)]
    if not hits:
        return "unknown"
    if any("Approved Lists" in s for s in hits):
        return "approved_lists"
    years = [int(y) for s in hits for y in re.findall(r"\b(1[89]\d\d|20\d\d)\b", s)]
    if all(s.startswith('"') for s in hits):
        return "no_standing"
    if years and max(years) >= 1980:
        return "post_1980"
    return "no_standing" if years else "unknown"


def main():
    cw = load_crosswalk()
    grec = load_genus_records()
    ehomd_fam = load_ehomd_families()
    ehomd_map = {r["query_species"]: r for r in csv.DictReader(open(EHOMD_MAP))}
    recs = {}
    for f in sorted(glob.glob(os.path.join(HERE, "cache", "tax_*.json"))):
        d = json.load(open(f))
        recs[d["label"]] = d

    unresolved_pass = [g for g, d in grec.items() if d.get("resolution_pass") != "all_candidates"]
    if unresolved_pass:
        print("%d genus records are not on the all-candidates pass; rerun "
              "resolve_genus_families.py first (e.g. %s)"
              % (len(unresolved_pass), ", ".join(sorted(unresolved_pass)[:4])), file=sys.stderr)
        return 1

    def fam(g):
        return (grec.get(g) or {}).get("family")

    # ---- 1. classify every (species, name class, prior genus) triple ----
    audit = []
    retained = {c: defaultdict(set) for c in CLASSES}
    for lab, r in cw.items():
        cur_f = r["ncbi_family"]
        on = ((recs.get(lab) or {}).get("record") or {}).get("other_names") or {}
        names = [s for v in on.values() for s in v]
        for cls in CLASSES:
            for g in [x for x in r[cls].split(";") if x]:
                pf, gr = fam(g), grec.get(g) or {}
                same = bool(pf and cur_f and pf == cur_f)
                if same:
                    retained[cls][lab].add(g)
                if pf and cur_f:
                    why = "same family" if same else "different family"
                elif not cur_f:
                    why = "species has no NCBI family"
                elif gr.get("rank") and gr["rank"] != "genus":
                    why = "prior name has no genus standing (rank %s)" % gr["rank"]
                elif gr.get("ambiguous"):
                    why = "more than one prokaryotic genus under this name"
                else:
                    why = "no prokaryotic genus record under this name"
                audit.append({
                    "label": lab, "name_class": cls.replace("prior_genus_", ""),
                    "current_genus": r["ncbi_genus"], "current_family": cur_f,
                    "prior_genus": g, "prior_family": pf or "",
                    "prior_genus_taxid": gr.get("taxid") or "",
                    "prior_genus_rank": gr.get("rank") or "",
                    "retained_by_family_bound": "yes" if same else "no",
                    "reason": why, "standing_1980": standing(names, g),
                })

    cols = list(audit[0].keys())
    with open(os.path.join(HERE, "..", "prior_genus_family_audit.tsv"), "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=cols, delimiter="\t", lineterminator="\n")
        w.writeheader()
        w.writerows(sorted(audit, key=lambda a: (a["label"], a["name_class"], a["prior_genus"])))

    syn = [a for a in audit if a["name_class"] == "synonym"]
    nr = sum(1 for a in syn if a["retained_by_family_bound"] == "yes")
    print("synonym-class prior-genus claims: %d retained, %d excluded, %d total"
          % (nr, len(syn) - nr, len(syn)))
    print("reasons for exclusion:")
    for why, n in sorted(defaultdict(int, {w: sum(1 for a in syn if a["reason"] == w)
                                           for a in syn
                                           for w in [a["reason"]]}).items(),
                         key=lambda kv: -kv[1]):
        if why != "same family":
            print("   %-52s %d" % (why, n))

    print("\n-- RETAINED by the family bound (distinct prior -> current genus pairs) --")
    seen = set()
    for a in sorted(syn, key=lambda a: (a["current_family"] or "", a["prior_genus"])):
        k = (a["prior_genus"], a["current_genus"])
        if a["retained_by_family_bound"] == "yes" and k not in seen:
            seen.add(k)
            mark = "  <- hand-named in D46" if HAND_PAIRS.get(a["current_genus"]) == \
                a["prior_genus"] else ""
            print("   %-22s -> %-22s %-22s [%s]%s"
                  % (a["prior_genus"], a["current_genus"], a["current_family"],
                     a["standing_1980"], mark))

    print("\n-- EXCLUDED: the prior genera making the most claims --")
    byg = defaultdict(lambda: [0, set()])
    for a in syn:
        if a["retained_by_family_bound"] == "no":
            byg[a["prior_genus"]][0] += 1
            byg[a["prior_genus"]][1].add(a["current_family"] or "(none)")
    for g, (n, fams) in sorted(byg.items(), key=lambda kv: (-kv[1][0], kv[0]))[:12]:
        print("   %-20s %2d claims across %d families | prior family: %-22s | %s"
              % (g, n, len(fams), fam(g) or "NONE", ", ".join(sorted(fams))[:46]))

    # ---- 2. the two checks the project lead asked for by name ----
    # The project lead named six pairs and predicted which way each should fall. Both lists are
    # checked against the fetched records rather than assumed.
    print("\n-- check: the pairs the project lead named --")
    print("   expected RETAINED (same family), including the two D46 named by hand:")
    for a, b in [("Bacteroides", "Phocaeicola"), ("Prevotella", "Segatella"),
                 ("Actinomyces", "Schaalia")]:
        print("   %-14s %-22s | %-14s %-22s | same family: %s"
              % (a, fam(a) or "NONE", b, fam(b) or "NONE",
                 "YES" if fam(a) and fam(a) == fam(b) else "NO"))
    print("   expected EXCLUDED (not same family):")
    for a, b in [("Micrococcus", "Veillonella"), ("Bacillus", "Escherichia"),
                 ("Bacterium", "Cutibacterium")]:
        print("   %-14s %-22s | %-14s %-22s | same family: %s"
              % (a, fam(a) or "NONE", b, fam(b) or "NONE",
                 "YES" if fam(a) and fam(a) == fam(b) else "NO"))

    print("\n-- check: family-level movement (Lactobacillaceae / Leuconostocaceae, 2020) --")
    LEUC = {"Leuconostoc", "Weissella", "Oenococcus", "Fructobacillus", "Convivina"}
    touched = [a for a in audit if a["prior_genus"] in LEUC or a["current_genus"] in LEUC]
    print("   former Leuconostocaceae genera anywhere in the crosswalk: %s"
          % (", ".join(sorted({a["prior_genus"] for a in touched})) if touched else "none"))
    lac = [a for a in syn if "Lactobacillaceae" in (a["current_family"] or "")
           or "Lactobacillaceae" in (a["prior_family"] or "")]
    for a in sorted(lac, key=lambda a: a["label"]):
        print("   %-34s %-16s (%-18s) -> %-20s (%-18s) retained=%s"
              % (a["label"], a["prior_genus"], a["prior_family"] or "none",
                 a["current_genus"], a["current_family"] or "none",
                 a["retained_by_family_bound"]))

    # ---- 3. panel counts ----
    hab = defaultdict(list)
    for f in sorted(glob.glob(os.path.join(PANELS, "*.tsv"))):
        for r in csv.DictReader(open(f), delimiter="\t"):
            if float(r["prevalence"]) >= CUT and r["species"] not in EXCLUDED_LABELS:
                hab[r["habitat"]].append(r["species"])

    def genus_set(s, scope):
        r = cw.get(s, {})
        g = {s.split(" ")[0]}                       # MetaPhlAn label genus, as panel_level2.py
        if scope == "current_naming":
            return g
        if r.get("ncbi_genus"):                     # union is over BOTH declared versions
            g.add(r["ncbi_genus"])
        if scope == "d46_as_measured":
            return g | {HAND_PAIRS[x] for x in list(g) if x in HAND_PAIRS}
        if scope.startswith("bound_"):
            for c in {"bound_synonym": ["prior_genus_synonym"],
                      "bound_syn_name": ["prior_genus_synonym", "prior_genus_name"],
                      "bound_all_classes": list(CLASSES),
                      "bound_all_plus_ehomd": list(CLASSES)}[scope]:
                g |= retained[c].get(s, set())
            if scope == "bound_all_plus_ehomd":
                eg = (ehomd_map.get(s) or {}).get("ehomd_genus") or ""
                if eg:
                    # eHOMD's unnamed genus groups are written "Family [G1]"; the family is the
                    # literal first token when the table has no row for the group itself
                    ef = ehomd_fam.get(eg) or (eg.split(" ")[0] if "[" in eg else None)
                    if ef and r.get("ncbi_family") and ef == r["ncbi_family"]:
                        g.add(eg)
            return g
        pri = {x for x in r.get("prior_genus_synonym", "").split(";") if x}
        if scope == "unbounded_synonym":
            return g | pri
        if scope == "standing_1980_only":
            on = ((recs.get(s) or {}).get("record") or {}).get("other_names") or {}
            nm = [t for v in on.values() for t in v]
            return g | {x for x in pri
                        if standing(nm, x) in ("approved_lists", "post_1980")}
        raise ValueError(scope)

    scopes = ["current_naming", "d46_as_measured", "bound_synonym", "bound_syn_name",
              "bound_all_classes", "bound_all_plus_ehomd", "standing_1980_only",
              "unbounded_synonym"]
    habs = sorted(hab)
    counts, members = {}, {}
    print("\n-- targets with a panel, per habitat; cut %.2f; Q20 rows excluded --" % CUT)
    print("   %-24s %s" % ("scope", "".join("%12s" % h[:11] for h in habs)))
    for sc in scopes:
        row = []
        for h in habs:
            sp = hab[h]
            G = {s: genus_set(s, sc) for s in sp}
            got = [t for t in sp if any(s != t and G[s] & G[t] for s in sp)]
            row.append(len(got))
            members.setdefault(sc, {})[h] = sorted(got)
        counts[sc] = dict(zip(habs, row))
        print("   %-24s %s" % (sc, "".join("%12d" % v for v in row)))
    print("   %-24s %s" % ("species at the cut", "".join("%12d" % len(hab[h]) for h in habs)))

    print("\n-- what the bound adds over D46 as measured --")
    for h in habs:
        a = set(members["d46_as_measured"][h])
        b = set(members["bound_all_plus_ehomd"][h])
        if b - a or a - b:
            print("   %-12s gains: %s" % (h, ", ".join(sorted(b - a)) or "none"))
            if a - b:
                print("   %-12s LOSES: %s" % (h, ", ".join(sorted(a - b))))

    json.dump({"cut": CUT, "excluded_labels": sorted(EXCLUDED_LABELS),
               "panel_counts": counts, "panel_members": members,
               "retained_pairs_synonym_class":
                   {k: sorted(v) for k, v in retained["prior_genus_synonym"].items()}},
              open(os.path.join(HERE, "family_bound_summary.json"), "w"),
              indent=1, sort_keys=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
