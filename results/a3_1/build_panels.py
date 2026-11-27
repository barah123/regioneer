"""Reconstruct D53's panel membership as a long-form panel definition file.

`family_bound_summary.json` stores the TARGETS that have at least one congener, not the panel
composition. The composition is rebuilt from the same inputs the bound used: a label's genus set
is its MetaPhlAn genus, its NCBI genus, and any prior genus the family bound retained; two labels
in one habitat are congeners when their genus sets intersect.

The reconstruction is CHECKED rather than trusted: the set of targets it produces must equal
`panel_members["bound_synonym"]` for every habitat, or the script stops. D53 records that all
three name classes give the same table, so the synonym class is the right scope to reproduce.
"""
import csv, json, os, sys, collections

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
CUT = 0.25
EXCLUDED = {"genus:Enterobacter", "genus:Streptococcus"}      # D55
OUT = os.path.join(HERE, "panels_d53.tsv")


def main():
    summ = json.load(open(os.path.join(HERE, "..", "a3_2", "family_bound_summary.json")))
    retained = {k: set(v) for k, v in summ["retained_pairs_synonym_class"].items()}
    cw = {r["label"]: r for r in csv.DictReader(
        open(os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")), delimiter="\t")}

    def genus_set(label):
        g = {label.split(" ")[0]}
        r = cw.get(label, {})
        if r.get("ncbi_genus"):
            g.add(r["ncbi_genus"])
        g |= retained.get(label, set())
        return g

    rows = []
    for hab_file in sorted(os.listdir(os.path.join(ROOT, "habitat_panels"))):
        if not hab_file.endswith(".tsv"):
            continue
        hab = hab_file[:-4]
        labs = [r["species"] for r in csv.DictReader(
            open(os.path.join(ROOT, "habitat_panels", hab_file)), delimiter="\t")
            if float(r["prevalence"]) >= CUT and r["species"] not in EXCLUDED]
        gs = {l: genus_set(l) for l in labs}
        targets = []
        for t in labs:
            nb = sorted(x for x in labs if x != t and gs[t] & gs[x])
            if not nb:
                continue
            targets.append(t)
            pid = "%s::%s" % (hab, t.replace(" ", "_"))
            rows.append(dict(panel_id=pid, species=t, role="target", habitat=hab,
                             neighbour_source="habitat_suggested"))
            for n in nb:
                rows.append(dict(panel_id=pid, species=n, role="neighbour", habitat=hab,
                                 neighbour_source="habitat_suggested"))
        want = sorted(summ["panel_members"]["bound_synonym"][hab])
        if sorted(targets) != want:
            miss = set(want) - set(targets); extra = set(targets) - set(want)
            print("MISMATCH in %s: reconstructed %d, stored %d" % (hab, len(targets), len(want)))
            print("  missing:", sorted(miss)[:6])
            print("  extra:  ", sorted(extra)[:6])
            return 1
        print("%-22s %3d panels reconstructed, matches the stored D53 membership" % (hab, len(targets)))

    cols = ["panel_id", "species", "role", "habitat", "neighbour_source"]
    with open(OUT, "w", newline="") as fh:
        w = csv.DictWriter(fh, cols, delimiter="\t")
        w.writeheader()
        w.writerows(rows)
    print("\nwrote %s: %d member rows over %d panels"
          % (os.path.relpath(OUT, ROOT), len(rows), len({r["panel_id"] for r in rows})))
    return 0


if __name__ == "__main__":
    sys.exit(main())
