"""Panel-level coverage, two constructions, because the first is degenerate.

(1) D34 as written: no same-genus restriction, so a target's neighbours are the most prevalent
    OTHER species in the habitat. Every target in a habitat then gets the SAME neighbour set,
    and all its panels stand or fall together on the thinnest shared neighbour.

(2) Congeners only: neighbours are species of the same genus present in the habitat. Panels
    then differ by target, which is what a neighbour panel is meant to be.
"""
import csv, glob, json, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
recs = {json.load(open(f))["species"]: json.load(open(f))
        for f in sorted(glob.glob(os.path.join(HERE, "cov_*.json")))}
hab = {}
for f in sorted(glob.glob(os.path.join(HERE, "..", "..", "habitat_panels", "*.tsv"))):
    rows = [r for r in csv.DictReader(open(f), delimiter="\t") if float(r["prevalence"]) >= 0.25]
    if rows:
        hab[rows[0]["habitat"]] = sorted(rows, key=lambda r: -float(r["prevalence"]))

genus = lambda s: s.split()[0]
dep = lambda s: recs[s]["complete_genomes"] + recs[s]["deposit_16S"]
gen = lambda s: recs[s]["complete_genomes"]

print("CONSTRUCTION 2 - congeners only, the panel a user would actually face")
print("%-22s %7s %9s %10s %9s %9s" % ("habitat", "panels", "median nb", "tier", ">=12", ">=5"))
out = []
for h, rows in hab.items():
    sp = [r["species"] for r in rows]
    for tname, f in (("A_complete_genomes", gen), ("A+B_deposit_16S", dep)):
        mins, nnb = [], []
        for t in sp:
            nb = [s for s in sp if s != t and genus(s) == genus(t)]
            if not nb:
                continue                      # no congener in the habitat: not a panel
            d = [f(t)] + [f(s) for s in nb]
            mins.append(min(d)); nnb.append(len(nb))
        if not mins:
            continue
        mins = np.array(mins, float)
        out.append({"habitat": h, "construction": "congeners_only", "tier": tname,
                    "n_panels": len(mins), "median_n_neighbours": float(np.median(nnb)),
                    "panel_frac_ge_12": float((mins >= 12).mean()),
                    "panel_frac_ge_5": float((mins >= 5).mean()),
                    "median_min_depth": float(np.median(mins))})
        print("%-22s %7d %9.0f %10s %8.1f%% %8.1f%%" % (
            h, len(mins), np.median(nnb), tname.split("_")[0],
            100*(mins >= 12).mean(), 100*(mins >= 5).mean()))

print("\nhow many species even have a congener in their habitat at the 25%% cut:")
for h, rows in hab.items():
    sp = [r["species"] for r in rows]
    withc = sum(1 for t in sp if any(s != t and genus(s) == genus(t) for s in sp))
    print("  %-22s %3d of %3d (%4.1f%%)" % (h, withc, len(sp), 100*withc/len(sp)))

with open(os.path.join(HERE, "..", "panel_coverage_congeners.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
