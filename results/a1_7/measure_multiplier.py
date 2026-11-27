"""A1.7 step 2b - measure the effective multiplier of full copy sets over one sequence
per organism. D20 requires this to be measured, not assumed at either end of 1x to 5-7x.

The gLM error curve was fitted where each organism contributed ONE 16S sequence. The
complete-genome tier gives each organism its whole copy set. Within-genome copies are
correlated, often identical, so the information gain is somewhere between 1x and the raw
copy count. The multiplier is the horizontal shift between two haplotype-discovery curves
measured on the same organisms:

  single : sample n genomes, take one randomly chosen copy from each
  full   : sample the same n genomes, take every copy

Discovery is reported as the fraction of the species' total distinct haplotypes seen, and
Good-Turing coverage C = 1 - f1/N is reported alongside it.

The equivalent threshold answers the question D20 poses: at how many organisms does the full
regime reach what the single regime reaches at 12?
"""
import csv, json, os
from collections import defaultdict
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SEED, N_REP, TARGET_N = 20261119, 200, 12

rows = list(csv.DictReader(open(os.path.join(HERE, "..", "genome_16s_copies.csv"))))
by_sp = defaultdict(lambda: defaultdict(list))
for r in rows:
    by_sp[r["species"]][r["assembly"]].append(r["seq_hash"])

rng = np.random.default_rng(SEED)
MAXN = 20
disc = {"single": defaultdict(list), "full": defaultdict(list)}
cov = {"single": defaultdict(list), "full": defaultdict(list)}
per_species, eligible = [], []

for sp, genomes in sorted(by_sp.items()):
    gl = sorted(genomes)
    total_hap = len({h for g in gl for h in genomes[g]})
    copies = [len(genomes[g]) for g in gl]
    distinct_within = [len(set(genomes[g])) for g in gl]
    per_species.append({
        "species": sp, "n_genomes": len(gl), "n_copies": sum(copies),
        "mean_copies_per_genome": round(float(np.mean(copies)), 3),
        "mean_distinct_per_genome": round(float(np.mean(distinct_within)), 3),
        "total_distinct_haplotypes": total_hap})
    if len(gl) < TARGET_N or total_hap < 2:
        continue
    eligible.append(sp)
    for n in range(1, min(MAXN, len(gl)) + 1):
        for _ in range(N_REP):
            pick = rng.choice(len(gl), n, replace=False)
            gs = [gl[i] for i in pick]
            full = [h for g in gs for h in genomes[g]]
            single = [genomes[g][rng.integers(len(genomes[g]))] for g in gs]
            for lab, seqs in (("full", full), ("single", single)):
                u = len(set(seqs))
                disc[lab][n].append(u / total_hap)
                f1 = sum(1 for v in __import__("collections").Counter(seqs).values() if v == 1)
                cov[lab][n].append(1 - f1 / len(seqs))

curve = []
for n in range(1, MAXN + 1):
    if n not in disc["single"]:
        continue
    curve.append({"n_genomes": n,
                  "discovery_single": float(np.mean(disc["single"][n])),
                  "discovery_full": float(np.mean(disc["full"][n])),
                  "coverage_single": float(np.mean(cov["single"][n])),
                  "coverage_full": float(np.mean(cov["full"][n])),
                  "n_obs": len(disc["single"][n])})

with open(os.path.join(HERE, "..", "a1_7_multiplier_curve.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(curve[0])); w.writeheader(); w.writerows(curve)
with open(os.path.join(HERE, "..", "a1_7_species_copy_summary.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(per_species[0])); w.writeheader(); w.writerows(per_species)

tgt = [c for c in curve if c["n_genomes"] == TARGET_N][0]["discovery_single"]
eq = None
for c in curve:
    if c["discovery_full"] >= tgt:
        eq = c["n_genomes"]; break
mult = TARGET_N / eq if eq else float("nan")

print("species with at least one complete genome: %d" % len(per_species))
print("eligible for the curve (>=%d genomes and >=2 haplotypes): %d" % (TARGET_N, len(eligible)))
print()
cps = np.array([p["mean_copies_per_genome"] for p in per_species])
dst = np.array([p["mean_distinct_per_genome"] for p in per_species])
print("copies per genome      : median %.2f   quartiles %.2f / %.2f" % (np.median(cps), np.percentile(cps,25), np.percentile(cps,75)))
print("DISTINCT copies/genome : median %.2f   quartiles %.2f / %.2f" % (np.median(dst), np.percentile(dst,25), np.percentile(dst,75)))
print("raw copy redundancy: a genome's copies collapse to %.0f%% as many distinct sequences" % (100*np.median(dst/np.maximum(cps,1e-9))))
print()
print("%9s %18s %16s %16s %16s" % ("n_genomes","discovery_single","discovery_full","cov_single","cov_full"))
for c in curve:
    print("%9d %18.4f %16.4f %16.4f %16.4f" % (c["n_genomes"], c["discovery_single"], c["discovery_full"], c["coverage_single"], c["coverage_full"]))
print()
print("single-regime discovery at n=%d: %.4f" % (TARGET_N, tgt))
print("full-regime reaches that at n=%s  ->  EFFECTIVE MULTIPLIER = %.2fx" % (eq, mult))
print("equivalent threshold in the complete-genome tier: %.1f organisms (12.4 / %.2f)" % (12.4/mult, mult))
json.dump({"target_n": TARGET_N, "discovery_single_at_target": tgt,
           "equivalent_n_full": eq, "multiplier": mult,
           "equivalent_threshold": 12.4/mult if eq else None,
           "n_species_eligible": len(eligible), "seed": SEED, "n_rep": N_REP},
          open(os.path.join(HERE, "..", "a1_7_multiplier.json"), "w"), indent=2)
