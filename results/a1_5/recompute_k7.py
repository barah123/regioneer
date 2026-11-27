"""A1.5 recomputed under D37 (k=7 primary, curve against k) and D38 (taxonomy and prevalence
only, no sequence comparison in panel construction).

In-scope habitats declared in D39 before this ran: adult gut, infant gut, oral, skin, vaginal.
"""
import csv, glob, json, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
recs = {json.load(open(f))["species"]: json.load(open(f))
        for f in sorted(glob.glob(os.path.join(HERE, "cov_*.json")))}
genus = lambda s: s.split()[0]
TIERS = {"A_complete_genomes": lambda s: recs[s]["complete_genomes"],
         "A+B_deposit_16S":    lambda s: recs[s]["complete_genomes"] + recs[s]["deposit_16S"]}
KS = [3, 5, 7, 10, 15, 20, 30, 50, None]

hab = {}
for f in sorted(glob.glob(os.path.join(HERE, "..", "..", "habitat_panels", "*.tsv"))):
    rows = [r for r in csv.DictReader(open(f), delimiter="\t") if float(r["prevalence"]) >= 0.25]
    if rows:
        hab[rows[0]["habitat"].replace("_PROVISIONAL", "")] = sorted(
            rows, key=lambda r: -float(r["prevalence"]))

def panels(rows, k, depth):
    """D38 clause 1: congeners in the habitat above the cut. k most prevalent of them."""
    sp = [r["species"] for r in rows]
    out = []
    for t in sp:
        nb = [s for s in sp if s != t and genus(s) == genus(t)]
        if not nb:
            continue
        if k is not None:
            nb = nb[:k]
        out.append(min([depth(t)] + [depth(s) for s in nb]))
    return np.array(out, float)

rows_out = []
print("COVERAGE AGAINST PANEL SIZE  (fraction of panels with every member at depth >= 12)\n")
print("%-12s %-18s %s" % ("habitat", "tier", "  ".join("k=%-4s" % (k if k else "all") for k in KS)))
for h, rws in hab.items():
    for tname, f in TIERS.items():
        cells = []
        for k in KS:
            m = panels(rws, k, f)
            v = float((m >= 12).mean()) if len(m) else float("nan")
            cells.append(v)
            rows_out.append({"habitat": h, "tier": tname, "k": k if k else "uncapped",
                             "n_panels": len(m), "frac_ge_12": round(v, 4),
                             "frac_ge_5": round(float((m >= 5).mean()), 4) if len(m) else None,
                             "median_min_depth": float(np.median(m)) if len(m) else None})
        print("%-12s %-18s %s" % (h, tname, "  ".join("%5.1f%%" % (100*c) for c in cells)))

with open(os.path.join(HERE, "..", "coverage_by_panel_size.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(rows_out[0])); w.writeheader(); w.writerows(rows_out)

print("\n\nD37 PRIMARY: k = 7.  D39: K2 at 30%% applied PER HABITAT.\n")
print("%-12s %10s %12s %10s   %s" % ("habitat", "panels", "median nb", "coverage", "K2 at 30%"))
for h, rws in hab.items():
    m = panels(rws, 7, TIERS["A+B_deposit_16S"])
    sp = [r["species"] for r in rws]
    nnb = [min(7, len([s for s in sp if s != t and genus(s) == genus(t)])) for t in sp
           if any(s != t and genus(s) == genus(t) for s in sp)]
    v = 100*(m >= 12).mean()
    print("%-12s %10d %12.0f %9.1f%%   %s" % (
        h, len(m), np.median(nnb), v, "FIRES - refuse by default" if v < 30 else "service"))
