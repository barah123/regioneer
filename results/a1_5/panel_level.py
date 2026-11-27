"""Panel-level coverage on the habitat frames. BEYOND A1.5's contract, which asks for
species-level counts. Computed because K2 is defined on panel coverage, not species coverage,
and the two differ: a panel clears a threshold only when EVERY member does.

Panel size is the open threshold flagged in D36. Coverage is therefore reported at several
caps, to show how strongly the answer depends on it.
"""
import csv, glob, json, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
recs = {}
for f in sorted(glob.glob(os.path.join(HERE, "cov_*.json"))):
    r = json.load(open(f))
    recs[r["species"]] = r

hab = {}
for f in sorted(glob.glob(os.path.join(HERE, "..", "..", "habitat_panels", "*.tsv"))):
    rows = [r for r in csv.DictReader(open(f), delimiter="\t") if float(r["prevalence"]) >= 0.25]
    if rows:
        hab[rows[0]["habitat"]] = sorted(rows, key=lambda r: -float(r["prevalence"]))

TIERS = {"A_complete_genomes": lambda r: r["complete_genomes"],
         "A+B_deposit_16S":    lambda r: r["complete_genomes"] + r["deposit_16S"]}
CAPS = [4, 8, 16, None]

print("%-22s %-20s %6s %8s %8s %8s" % ("habitat", "tier", "cap", "panels", ">=12", ">=5"))
out = []
for h, rows in hab.items():
    for tname, f in TIERS.items():
        for cap in CAPS:
            mins = []
            for i, tgt in enumerate(rows):
                others = [r for j, r in enumerate(rows) if j != i]
                if cap is not None:
                    others = others[:cap]
                members = [tgt] + others
                d = [f(recs[m["species"]]) for m in members if m["species"] in recs]
                if d:
                    mins.append(min(d))
            if not mins:
                continue
            mins = np.array(mins, float)
            out.append({"habitat": h, "tier": tname, "cap": cap if cap else "uncapped",
                        "n_panels": len(mins), "panel_frac_ge_12": float((mins >= 12).mean()),
                        "panel_frac_ge_5": float((mins >= 5).mean()),
                        "median_min_depth": float(np.median(mins))})
            print("%-22s %-20s %6s %8d %7.1f%% %7.1f%%" % (
                h, tname, cap if cap else "all", len(mins),
                100*(mins >= 12).mean(), 100*(mins >= 5).mean()))
with open(os.path.join(HERE, "..", "panel_coverage_habitat_frames.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
print("\nwrote results/panel_coverage_habitat_frames.csv")
