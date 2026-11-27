"""Activity A1.2 - ragged (non-uniform) panel depths.

Question: among panels CALLED resolvable, does the realised error rate track min_depth or
mean_depth? That determines the FORM of the abstention rule. This activity reports the
comparison only and does not choose between the two statistics.

Inputs, named exactly:
  slices  ../gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step1c_slices.json
  script  ../gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/scripts/step2_reference_incompleteness.py
  grid    ../gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json
  species labels  ../gLM/.../phase4_locked_test/raw_species_test/*.json  (isolate_group -> species_query)

The original grid subsampled EVERY species in a block to the same depth. Here every species is
held at full depth except one, which is thinned to 2, 3, 5, 10, 20 in turn, rotating across the
target and each neighbour. 20 replicates per cell, the same four spans.

`ceiling_bal` and the RESOLVABLE = 0.99 cut are reproduced verbatim from
step2_reference_incompleteness.py so the two grids are comparable. The original grid's own
outputs are not read, altered or overwritten.

Reproducibility note on the input script: step2 seeds with Python's builtin hash() of a tuple
containing strings, which is salted per process, so the original 8,000-row grid is not
bit-reproducible from that script. This activity instead seeds from an explicit integer
sequence and is reproducible.

Writes results/ragged_depth.csv and results/ragged_depth_models.md.
"""
import csv, json, os
from collections import defaultdict, Counter
import numpy as np

GLM = ("/Users/phil/Desktop/Research papers/gLM/"
       "Benchmarking Genomic Embeddings for 16S Discrimination")
MAN = os.path.join(GLM, "benchmarking manuscript")
OUT = os.path.dirname(os.path.abspath(__file__))

SPANS = ["V4", "A_V4_515F_806R", "A_V3V4_341F_806R", "A_V1V3_27F_534R"]   # as the original grid
DEPTHS = [2, 3, 5, 10, 20]
N_REP = 20
RESOLVABLE = 0.99
SEED = 20261118
N_SPLITS = 1000


def ceiling_bal(seqs, y):                      # verbatim from step2_reference_incompleteness.py
    y = np.asarray(y)
    n_t, n_n = int((y == 1).sum()), int((y == 0).sum())
    if not n_t or not n_n:
        return float("nan")
    c = defaultdict(lambda: [0, 0])
    for s, lab in zip(seqs, y):
        c[s][0 if lab == 1 else 1] += 1
    return sum(max(a / (2 * n_t), b / (2 * n_n)) for a, b in c.values())


data = json.load(open(os.path.join(MAN, "results", "step1c_slices.json")))
sp_of = {}
raw = os.path.join(GLM, "phase4_locked_test", "raw_species_test")
for f in sorted(os.listdir(raw)):
    if f.endswith(".json"):
        for r in json.load(open(os.path.join(raw, f))):
            sp_of[r["isolate_group"]] = r.get("species_query", "?")

rows = []
skipped = []
for bi, (b, per) in enumerate(sorted(data.items())):
    for si, span in enumerate(SPANS):
        v = per.get(span)
        if not v:
            skipped.append((b, span, "span absent"))
            continue
        iso, seqs, y = v["iso"], v["seq"], np.array(v["y"])
        if len(set(y.tolist())) < 2:
            skipped.append((b, span, "one class only"))
            continue
        full = ceiling_bal(seqs, y)
        res_full = int(full >= RESOLVABLE)
        by_sp = defaultdict(list)
        for i, g in enumerate(iso):
            by_sp[sp_of.get(g, "?")].append(i)
        members = sorted(by_sp)
        for mi, thin_sp in enumerate(members):
            for d in DEPTHS:
                # realised depth per species: everyone full except the thinned one
                real = {s_: (min(d, len(ix)) if s_ == thin_sp else len(ix))
                        for s_, ix in by_sp.items()}
                mn, mean = min(real.values()), sum(real.values()) / len(real)
                for rep in range(N_REP):
                    rng = np.random.default_rng([SEED, bi, si, mi, d, rep])
                    keep = []
                    for s_, ix in by_sp.items():
                        if s_ == thin_sp and len(ix) > d:
                            keep.extend(rng.choice(ix, d, replace=False).tolist())
                        else:
                            keep.extend(ix)
                    ys = y[keep]
                    if len(set(ys.tolist())) < 2:
                        skipped.append((b, span, "one class after thinning %s d=%d rep=%d"
                                        % (thin_sp, d, rep)))
                        continue
                    naive = ceiling_bal([seqs[i] for i in keep], ys)
                    called = int(naive >= RESOLVABLE)
                    rows.append({
                        "panel": b, "span": span, "thinned_species": thin_sp,
                        "thinned_is_target": int(y[by_sp[thin_sp][0]] == 1),
                        "depth": d, "replicate": rep,
                        "min_depth": mn, "mean_depth": round(mean, 4),
                        "n_kept": len(keep), "n_full": len(iso),
                        "ceiling_full": full, "ceiling_naive": naive,
                        "resolvable_full": res_full,
                        "called_resolvable": called,
                        "was_correct": int(called == res_full),
                    })

with open(os.path.join(OUT, "ragged_depth.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0]))
    w.writeheader(); w.writerows(rows)

# ---- cell-level error rate among panels CALLED resolvable -------------------------------
cells = defaultdict(list)
for r in rows:
    cells[(r["panel"], r["span"], r["thinned_species"], r["depth"])].append(r)

cell_rows, no_call = [], 0
for key, rs in sorted(cells.items()):
    called = [r for r in rs if r["called_resolvable"] == 1]
    if not called:
        no_call += 1
        continue
    cell_rows.append({
        "panel": key[0], "span": key[1], "thinned_species": key[2], "depth": key[3],
        "min_depth": rs[0]["min_depth"], "mean_depth": rs[0]["mean_depth"],
        "n_reps": len(rs), "n_called_resolvable": len(called),
        "error_rate": sum(1 for r in called if r["was_correct"] == 0) / len(called),
    })

panel = np.array([c["panel"] for c in cell_rows])
err = np.array([c["error_rate"] for c in cell_rows], float)
X = {"min_depth": np.array([c["min_depth"] for c in cell_rows], float),
     "mean_depth": np.array([c["mean_depth"] for c in cell_rows], float)}
blocks = np.array(sorted(set(panel.tolist())))


def ols(x, yv):
    A = np.column_stack([np.ones_like(x), x])
    coef, *_ = np.linalg.lstsq(A, yv, rcond=None)
    pred = A @ coef
    rss = float(((yv - pred) ** 2).sum())
    return coef, rss, pred


def aic_gauss(rss, n, n_params=3):
    """Gaussian MLE AIC = -2 logL + 2p, p = intercept + slope + residual variance."""
    ll = -0.5 * n * (np.log(2 * np.pi) + np.log(rss / n) + 1)
    return float(-2 * ll + 2 * n_params)


fit = {}
n = len(err)
for name, x in X.items():
    coef, rss, pred = ols(x, err)
    r2 = 1 - rss / float(((err - err.mean()) ** 2).sum())
    fit[name] = {"coef": coef, "rss": rss, "r2_in": r2, "aic": aic_gauss(rss, n)}

rng = np.random.default_rng(SEED)
oos = {k: np.empty(N_SPLITS) for k in X}
for s in range(N_SPLITS):
    perm = rng.permutation(blocks)
    tr = np.isin(panel, perm[:10].tolist())
    te = ~tr
    for name, x in X.items():
        A = np.column_stack([np.ones(tr.sum()), x[tr]])
        coef, *_ = np.linalg.lstsq(A, err[tr], rcond=None)
        pred = coef[0] + coef[1] * x[te]
        sst = float(((err[te] - err[te].mean()) ** 2).sum())
        oos[name][s] = 1 - float(((err[te] - pred) ** 2).sum()) / sst if sst > 0 else np.nan

# ---- structural check on the specified outcome -----------------------------------------
called_rows = [r for r in rows if r["called_resolvable"] == 1]
same = all(r["was_correct"] == r["resolvable_full"] for r in called_rows)
mismatch = sum(1 for c in cell_rows
               if abs(c["error_rate"] - (1 - dict(
                   ((r["panel"], r["span"]), r["resolvable_full"]) for r in rows)[
                       (c["panel"], c["span"])])) > 1e-12)
bs = {(r["panel"], r["span"]): r["resolvable_full"] for r in rows}
n_bs, n_res = len(bs), sum(bs.values())
notres = [r for r in rows if r["resolvable_full"] == 0]
fp_by_depth = []
for d in DEPTHS:
    sub = [r for r in notres if r["depth"] == d]
    fp_by_depth.append((d, len(sub), sum(r["called_resolvable"] for r in sub) / len(sub)))

d_aic = fit["min_depth"]["aic"] - fit["mean_depth"]["aic"]
med = {k: float(np.nanmedian(v)) for k, v in oos.items()}

with open(os.path.join(OUT, "ragged_depth_models.md"), "w") as f:
    W = f.write
    W("# A1.2 - ragged-depth extension: does error track min_depth or mean_depth?\n\n")
    W("**Activity:** A1.2. **Date:** 18 November 2026. **Seed:** %d. "
      "**Frame:** `gLM-screened` (DECISIONS.md D16, D19).\n\n" % SEED)
    W("## Design\n\n")
    W("Every species in a panel held at full depth except one, which is thinned to 2, 3, 5, 10 "
      "and 20 in turn, rotating across the target and each neighbour. %d replicates per cell, "
      "the same four spans as the original grid. `ceiling_bal` and the resolvable cut of 0.99 "
      "are reproduced verbatim from `step2_reference_incompleteness.py`.\n\n" % N_REP)
    W("**Rows:** %d. Expected from the contract's formula (sum over panels and spans of "
      "members x 5 depths x %d replicates) = 34,400. Cells skipped: %d.\n\n"
      % (len(rows), N_REP, len(skipped)))
    W("`min_depth` and `mean_depth` are the realised isolate-group counts per species after "
      "thinning, so they are fixed within a cell and vary across cells.\n\n")
    W("## Unit of analysis for the models\n\n")
    W("One cell = (panel, span, thinned species, depth). The outcome is that cell's **error "
      "rate among the replicates called resolvable** - the share of wrong `resolvable` "
      "verdicts, which is the quantity D13's tolerance is defined on.\n\n")
    W("**Cells with at least one resolvable call: %d.** %d cells had no replicate called "
      "resolvable and so have no error rate; they are absent from the models and present in "
      "the CSV.\n\n" % (n, no_call))
    W("## Structural finding - read this before the model table\n\n")
    W("Among rows called resolvable, `was_correct` is always equal to `resolvable_full`: "
      "verified True on all %d such rows. `resolvable_full` is a property of the "
      "(panel, span) pair alone, fixed before any thinning. So the outcome this activity was "
      "asked to model - the error rate among panels called resolvable - is exactly "
      "`1 - resolvable_full` for the panel and span, in all %d cells with a defined value "
      "(%d cells disagree). It carries no information about depth by construction, and that is "
      "why both models below fit nothing.\n\n" % (len(called_rows), n, mismatch))
    W("Of the %d (panel, span) pairs, %d are genuinely resolvable at full depth and %d are "
      "not. Cell error rates are therefore 0 or 1 and never in between.\n\n"
      % (n_bs, n_res, n_bs - n_res))
    W("Depth does affect whether a **call** is made. Among the %d evaluations whose truth is "
      "not resolvable, the rate of a wrong `resolvable` call falls with the thinning depth:\n\n"
      % len(notres))
    W("| thinning depth | n | rate of a wrong resolvable call |\n| ---: | ---: | ---: |\n")
    for d, nn, fp in fp_by_depth:
        W("| %d | %d | %.4f |\n" % (d, nn, fp))
    W("\nThat table is a descriptive breakdown, not a model. Whether the abstention rule's "
      "outcome should be defined this way instead is a change of estimand, which is on the "
      "never-decide list, so it is logged as OPEN_QUESTIONS Q4 and not acted on here.\n\n")
    W("## Models\n\n")
    W("Both are ordinary least squares with an intercept and one predictor, fitted on all %d "
      "cells. Identical functional form and identical parameter count, so the AIC difference "
      "does not depend on which AIC convention is used.\n\n" % n)
    W("| model | slope | in-sample R² | AIC |\n| --- | ---: | ---: | ---: |\n")
    for name in ("min_depth", "mean_depth"):
        W("| error rate ~ %s | %+.6f | %.4f | %.1f |\n"
          % (name, fit[name]["coef"][1], fit[name]["r2_in"], fit[name]["aic"]))
    W("\n**AIC difference (min_depth minus mean_depth): %+.1f.** " % d_aic)
    W("Lower AIC is the better fit of the two.\n\n")
    W("## Out-of-sample R², 10/10 block splits\n\n")
    W("Fitted on 10 panels, evaluated on the 10 held out, over %d random splits. The contract "
      "says \"a 10/10 block split\"; any single split is one draw from this distribution, so "
      "the distribution is reported instead of one arbitrary split.\n\n" % N_SPLITS)
    W("| model | median | lower quartile | upper quartile | 5th percentile |\n")
    W("| --- | ---: | ---: | ---: | ---: |\n")
    for name in ("min_depth", "mean_depth"):
        v = oos[name]
        W("| error rate ~ %s | **%.4f** | %.4f | %.4f | %.4f |\n"
          % (name, np.nanmedian(v), np.nanpercentile(v, 25), np.nanpercentile(v, 75),
             np.nanpercentile(v, 5)))
    diff = oos["min_depth"] - oos["mean_depth"]
    W("\nPer-split difference in out-of-sample R² (min_depth minus mean_depth): median %+.4f, "
      "and min_depth is the higher of the two in %.1f%% of splits.\n"
      % (np.nanmedian(diff), 100 * np.nanmean(diff > 0)))
    W("\n## Which statistic fits better, and by how much\n\n")
    better_aic = "min_depth" if d_aic < 0 else "mean_depth"
    better_oos = "min_depth" if med["min_depth"] > med["mean_depth"] else "mean_depth"
    W("- By AIC: **%s**, by %.1f AIC units.\n" % (better_aic, abs(d_aic)))
    W("- By median out-of-sample R²: **%s**, by %.4f (%.4f against %.4f).\n"
      % (better_oos, abs(med["min_depth"] - med["mean_depth"]),
         med[better_oos], med["min_depth" if better_oos == "mean_depth" else "mean_depth"]))
    W("\n**Both differences are between two models that explain essentially nothing.** "
      "In-sample R² is %.4f and %.4f; median out-of-sample R² is %.4f and %.4f, both negative, "
      "meaning each model predicts held-out cells worse than the held-out mean does. On this "
      "outcome the two statistics are not close to each other so much as both uninformative, "
      "for the structural reason given above. No tie is broken and no recommendation is made "
      "about which statistic the abstention rule should key on; that is a decision and it is "
      "not part of this activity.\n"
      % (fit["min_depth"]["r2_in"], fit["mean_depth"]["r2_in"],
         med["min_depth"], med["mean_depth"]))
    W("\n## Sources\n\n")
    W("- slices: `%s`\n" % os.path.join(MAN, "results", "step1c_slices.json"))
    W("- original script reproduced from: `%s`\n"
      % os.path.join(MAN, "scripts", "step2_reference_incompleteness.py"))
    W("- species labels: `%s/*.json`\n" % raw)
    W("- this script: `results/a1_2_ragged_depth.py`\n")

print("rows written: %d   (contract expects 34,400)   cells skipped: %d" % (len(rows), len(skipped)))
print("cells with >=1 resolvable call: %d   cells with none: %d" % (n, no_call))
for name in ("min_depth", "mean_depth"):
    print("%-10s  slope %+0.6f  in-sample R2 %.4f  AIC %.1f  median out-of-sample R2 %.4f"
          % (name, fit[name]["coef"][1], fit[name]["r2_in"], fit[name]["aic"], med[name]))
print("AIC difference (min - mean): %+.1f" % d_aic)
print("\nstructural check: was_correct == resolvable_full on all called rows:", same)
print("cells disagreeing with 1 - resolvable_full:", mismatch, "of", n)
print("(panel, span) pairs:", n_bs, " resolvable at full depth:", n_res)
print("wrong-call rate among truth-not-resolvable, by depth:",
      ", ".join("d%d %.4f" % (d, fp) for d, _, fp in fp_by_depth))
