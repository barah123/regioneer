"""A1.5 analysis - coverage per habitat x tier, at both D34 cuts. No tier is merged."""
import csv, glob, json, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, "..")
recs = [json.load(open(f)) for f in sorted(glob.glob(os.path.join(HERE, "cov_*.json")))]
print("species records: %d" % len(recs))
bad = [r["species"] for r in recs if r["complete_genomes"] is None]
print("failed queries: %d" % len(bad))

TIERS = {
    "A_complete_genomes":  lambda r: r["complete_genomes"],
    "A+B_curated_16S":     lambda r: r["complete_genomes"] + r["curated_16S"],
    "A+B_deposit_16S":     lambda r: r["complete_genomes"] + r["deposit_16S"],
}
THR = (5, 12, 20, 60)
rows = []
for cut, cutname in ((0.25, "D34 membership cut 0.25"), (0.10, "D34 sensitivity cut 0.10")):
    for hab in sorted({h for r in recs for h, p in r["habitats"]}):
        sub = [r for r in recs if any(h == hab and p >= cut for h, p in r["habitats"])]
        sub = [r for r in sub if r["complete_genomes"] is not None]
        if not sub:
            continue
        for tname, f in TIERS.items():
            d = np.array([f(r) for r in sub], float)
            rows.append({
                "habitat": hab, "prevalence_cut": cut, "tier": tname,
                "n_species": len(d),
                "median_depth": float(np.median(d)),
                "q1": float(np.percentile(d, 25)), "q3": float(np.percentile(d, 75)),
                "n_zero": int((d == 0).sum()),
                "frac_ge_5": float((d >= 5).mean()), "frac_ge_12": float((d >= 12).mean()),
                "frac_ge_20": float((d >= 20).mean()), "frac_ge_60": float((d >= 60).mean()),
                "source": "NCBI assembly and nuccore esearch",
                "retrieval_date": recs[0]["query_date"],
                "frame_note": cutname,
            })
with open(os.path.join(RES, "coverage_by_frame.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
print("wrote coverage_by_frame.csv: %d cells" % len(rows))

print("\n%-22s %-20s %5s %7s %8s %8s %8s %8s" % ("habitat","tier","n","median","ge5","ge12","ge20","ge60"))
for r in rows:
    if r["prevalence_cut"] != 0.25: continue
    print("%-22s %-20s %5d %7.0f %7.1f%% %7.1f%% %7.1f%% %7.1f%%" % (
        r["habitat"], r["tier"], r["n_species"], r["median_depth"],
        100*r["frac_ge_5"], 100*r["frac_ge_12"], 100*r["frac_ge_20"], 100*r["frac_ge_60"]))

# the named vs unnamed split, which is a property of the unselected frame
import re
named = [r for r in recs if re.match(r"^[A-Z][a-z]+ [a-z0-9-]+$", r["species"])]
unnamed = [r for r in recs if r not in named]
print("\nnamed binomials: %d   unnamed (sp., oral taxon, strain codes): %d" % (len(named), len(unnamed)))
for lab, grp in (("named", named), ("unnamed", unnamed)):
    d = np.array([r["complete_genomes"] for r in grp if r["complete_genomes"] is not None], float)
    e = np.array([r["complete_genomes"] + r["deposit_16S"] for r in grp if r["complete_genomes"] is not None], float)
    print("  %-8s complete genomes: median %4.0f, %4.1f%% at >=12, %4.1f%% at zero | +deposits: %4.1f%% at >=12"
          % (lab, np.median(d), 100*(d>=12).mean(), 100*(d==0).mean(), 100*(e>=12).mean()))
