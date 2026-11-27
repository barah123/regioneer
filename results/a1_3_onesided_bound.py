"""Activity A1.3 - one-sided 95% lower confidence bound on the ambiguity ceiling.

Input: the existing 8,000-row subsampling grid (20 blocks x 4 spans x 5 depths x 20 reps),
imported under DECISIONS.md D16 for activities A1.2-A1.4 only, frame `gLM-screened`.

The grid's quantities: `ceiling_full` is the ceiling computed on the block's full reference and
treated as ground truth; `ceiling_naive` is the ceiling recomputed from a reference subsampled
to `depth` genomes per species; `bias = ceiling_naive - ceiling_full` (verified on all 8,000
rows). The naive estimate is optimistic because haplotypes that were not observed cannot be
seen to collide.

Bound, keyed on depth, fitted on calibration blocks only:

    q(d) = 95th percentile of bias among CALIBRATION rows at depth d
    L    = ceiling_naive - q(d)

One-sided coverage on a held-out row is then 1 if ceiling_full >= L, which is equivalent to
bias <= q(d). Percentiles use numpy's default linear interpolation. L is not clipped to [0, 1];
clipping cannot change coverage, since a bound below 0 is satisfied by every ceiling.

Design: 1,000 random 10/10 splits of the 20 blocks, seed 20261118. Calibrate on one half,
measure one-sided coverage on the other. No split is dropped for any reason.

Writes results/onesided_coverage.csv, results/onesided_coverage.md, results/onesided_coverage.png.

Two-sided coverage is not computed. No pass or fail judgement is made; the threshold lives in
DECISIONS.md D12 (K1) and applying it is not part of this activity.
"""
import csv, json, os
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

GRID = ("/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for "
        "16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json")
OUT = os.path.dirname(os.path.abspath(__file__))
N_SPLITS = 1000
SEED = 20261118
NOMINAL = 0.95

rows = json.load(open(GRID))["rows"]
assert len(rows) == 8000, len(rows)
assert all(abs(r["bias"] - (r["ceiling_naive"] - r["ceiling_full"])) < 1e-9 for r in rows)

block = np.array([r["block"] for r in rows])
depth = np.array([r["depth"] for r in rows])
bias = np.array([r["bias"] for r in rows], dtype=float)
blocks = np.array(sorted(set(block.tolist())))
depths = np.array(sorted(set(depth.tolist())))
assert len(blocks) == 20 and len(depths) == 5

rng = np.random.default_rng(SEED)
out_rows = []
cov_all = np.empty(N_SPLITS)
cov_by_depth = {int(d): np.empty(N_SPLITS) for d in depths}
q_by_depth = {int(d): np.empty(N_SPLITS) for d in depths}

for s in range(N_SPLITS):
    perm = rng.permutation(blocks)
    cal_b, test_b = set(perm[:10].tolist()), set(perm[10:].tolist())
    in_cal = np.isin(block, list(cal_b))
    in_test = ~in_cal

    # fit on calibration blocks only
    q = {}
    for d in depths:
        q[int(d)] = float(np.percentile(bias[in_cal & (depth == d)], 100 * NOMINAL))

    covered = np.zeros(in_test.sum(), dtype=bool)
    td = depth[in_test]
    tb = bias[in_test]
    for d in depths:
        m = td == d
        covered[m] = tb[m] <= q[int(d)]
        cov_by_depth[int(d)][s] = covered[m].mean()
        q_by_depth[int(d)][s] = q[int(d)]

    cov_all[s] = covered.mean()
    out_rows.append({
        "split_id": s,
        "calibration_blocks": "|".join(sorted(cal_b)),
        "test_blocks": "|".join(sorted(test_b)),
        "onesided_coverage": round(float(cov_all[s]), 6),
        "n_obs_test": int(in_test.sum()),
        "n_obs_calibration": int(in_cal.sum()),
    })

with open(os.path.join(OUT, "onesided_coverage.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(out_rows[0]))
    w.writeheader(); w.writerows(out_rows)

med = float(np.median(cov_all))
q1, q3 = (float(np.percentile(cov_all, 25)), float(np.percentile(cov_all, 75)))
p5 = float(np.percentile(cov_all, 5))

fig, ax = plt.subplots(figsize=(7.2, 4.2))
ax.hist(cov_all, bins=40, color="#4878a8", edgecolor="white", linewidth=0.5)
ax.axvline(NOMINAL, color="#b03030", linewidth=1.8, label="nominal 0.95")
ax.axvline(med, color="#222222", linewidth=1.4, linestyle="--",
           label="median %.4f" % med)
ax.axvline(p5, color="#888888", linewidth=1.2, linestyle=":",
           label="5th percentile %.4f" % p5)
ax.set_xlabel("out-of-sample one-sided coverage (held-out blocks)")
ax.set_ylabel("number of splits")
ax.set_title("A1.3  one-sided 95%% lower bound: coverage over %d random 10/10 block splits"
             % N_SPLITS, fontsize=10)
ax.legend(frameon=False, fontsize=9)
fig.tight_layout()
fig.savefig(os.path.join(OUT, "onesided_coverage.png"), dpi=160)

with open(os.path.join(OUT, "onesided_coverage.md"), "w") as f:
    W = f.write
    W("# A1.3 - one-sided 95% lower confidence bound on the ambiguity ceiling\n\n")
    W("**Activity:** A1.3. **Date:** 18 November 2026. **Seed:** %d.\n\n" % SEED)
    W("**Unit of analysis:** one split of the 20 blocks into 10 calibration and 10 held-out "
      "blocks. Coverage within a split is measured over that split's held-out rows.\n")
    W("**Frame:** `gLM-screened` (DECISIONS.md D16, D19). **n splits:** %d. "
      "**Rows per split:** %d held out, %d used for calibration.\n\n"
      % (N_SPLITS, out_rows[0]["n_obs_test"], out_rows[0]["n_obs_calibration"]))
    W("## Bound\n\n")
    W("Fitted on calibration blocks only, keyed on depth:\n\n")
    W("```\nq(d) = 95th percentile of (ceiling_naive - ceiling_full) among calibration rows "
      "at depth d\nL    = ceiling_naive - q(d)\n```\n\n")
    W("A held-out row is covered when `ceiling_full >= L`. The form was fixed before any "
      "held-out coverage was computed and was not adjusted afterwards.\n\n")
    W("## Result - distribution of out-of-sample one-sided coverage\n\n")
    W("| statistic | value |\n| --- | ---: |\n")
    W("| median | **%.4f** |\n" % med)
    W("| lower quartile | %.4f |\n" % q1)
    W("| upper quartile | %.4f |\n" % q3)
    W("| 5th percentile | %.4f |\n" % p5)
    W("| minimum | %.4f |\n" % cov_all.min())
    W("| maximum | %.4f |\n" % cov_all.max())
    W("\nNominal coverage is 0.95. Plot: `results/onesided_coverage.png`, with 0.95 marked.\n\n")
    W("No split was dropped. Two-sided coverage was not computed. Whether this result meets "
      "any threshold is not assessed here; K1 lives in DECISIONS.md D12 and applying it is not "
      "part of this activity.\n\n")
    W("## Beyond the output contract, logged and flagged\n\n")
    W("The two tables below were not requested by A1.1-A1.6's contracts. They are reported "
      "because the bound is keyed on depth and these say how it behaves per key. They feed no "
      "conclusion in this file.\n\n")
    W("Out-of-sample one-sided coverage by depth, across the same %d splits:\n\n" % N_SPLITS)
    W("| depth | median | lower quartile | upper quartile | 5th percentile |\n")
    W("| ---: | ---: | ---: | ---: | ---: |\n")
    for d in depths:
        c = cov_by_depth[int(d)]
        W("| %d | %.4f | %.4f | %.4f | %.4f |\n" % (
            d, np.median(c), np.percentile(c, 25), np.percentile(c, 75), np.percentile(c, 5)))
    W("\nThe calibrated margin `q(d)` itself, in ceiling units (percentage points of the "
      "ceiling), across the same splits:\n\n")
    W("| depth | median q(d) | lower quartile | upper quartile |\n| ---: | ---: | ---: | ---: |\n")
    for d in depths:
        q = q_by_depth[int(d)]
        W("| %d | %.4f | %.4f | %.4f |\n" % (
            d, np.median(q), np.percentile(q, 25), np.percentile(q, 75)))
    W("\n## Source\n\n- grid: `%s`\n- script: `results/a1_3_onesided_bound.py`\n" % GRID)

print("splits: %d   rows per split: %d test / %d calibration"
      % (N_SPLITS, out_rows[0]["n_obs_test"], out_rows[0]["n_obs_calibration"]))
print("out-of-sample ONE-SIDED coverage:")
print("   median          %.4f" % med)
print("   quartiles       %.4f / %.4f" % (q1, q3))
print("   5th percentile  %.4f" % p5)
print("   min / max       %.4f / %.4f" % (cov_all.min(), cov_all.max()))
print("\nby depth (median):", ", ".join("d%d %.4f" % (d, np.median(cov_by_depth[int(d)])) for d in depths))
print("median q(d):       ", ", ".join("d%d %.4f" % (d, np.median(q_by_depth[int(d)])) for d in depths))
