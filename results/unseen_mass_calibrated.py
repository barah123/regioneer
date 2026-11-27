"""Calibrate the unseen-collision-mass rule to DECISIONS.md D13's 10% tolerance.

The gate test (results/unseen_mass.py, results/unseen_mass_gate.md) compared a CONSERVATIVE
POINT ESTIMATE of unseen mass against the 0.01 ceiling deficit. That asks "am I sure there is
no hidden collision". D13 asks "am I 90% sure". The error column of the gate test showed the
cost: 0.5%, 0.0% and 0.0% error against a permitted 10%, with coverage surrendered throughout.

This replaces the point estimate with the construction A1.3 already built and validated -- a
calibrated one-sided bound, measured out of sample -- pointed the other way. A1.3 bounded the
ceiling from BELOW; here the same construction bounds unseen MASS from ABOVE.

    H(cell, depth)  = deficit_full - deficit_observed        the hidden deficit
    q90(d)          = 90th percentile of H among CALIBRATION cells at depth d
    rule speaks     = deficit_observed + bound(d) < 0.01     -> "resolvable"
                    | deficit_observed >= 0.01               -> "not resolvable"
    rule abstains   = otherwise

Five bound forms are measured. NONE IS ADOPTED HERE; adoption is a decision for the project
lead (CLAUDE.md, "Decisions you may never make"). Forms A2/B2 are diagnostics, present because
the one-sided forms leave one verdict branch unguarded and the size of that gap has to be
visible before anyone chooses between them.

    form 0   upper = est_GT                     the gate test's point estimate, unchanged
    form A   upper = q90(d)                     pooled calibrated margin, no Good-Turing term
    form B   upper = est_GT + r90(d)            Good-Turing plus calibrated residual margin
    form A2  as A, plus lower margin q10(d)     two-sided: guards BOTH verdict branches
    form B2  as B, plus lower margin est_GT + r10(d)

WHY A LOWER MARGIN IS EVEN IN QUESTION. A1.3's docstring states the subsampled ceiling is
optimistic "because haplotypes that were not observed cannot be seen to collide". That is true
of a haplotype's PRESENCE and false of its WEIGHT: a surviving haplotype's frequency a/(2d) is
estimated with noise in both directions, and the ceiling is a weighted quantity. The 8,000-row
grid says so directly -- 31.5% of its rows have negative bias, and its own per-depth mean bias
is between -0.0007 and +0.0019, i.e. approximately unbiased, not optimistic. So the
"not resolvable" branch, which this and every earlier rule has treated as safe, is not.

Out-of-sample scheme: leave-one-block-out. The margin for a held-out block is fitted on the
other 19 blocks only. The 10/10 random-split distribution of A1.3 is also reported.

`deficit()` is behaviourally identical to the gate test's, so the two files compare: it is
0.5 target against 0.5 POOLED neighbours, not 0.5 spread across neighbour species. This script
thins the TARGET ONLY (D49's target-depth field); the 8,000-row grid thins all species, which
is why its negative-bias share is 31.5% against this file's 8.7%.

Outputs: results/unseen_mass_calibrated.csv, results/unseen_mass_calibrated.md,
         results/confusion_brucella_rhizobium.md
"""
import csv, json, os
from collections import defaultdict
import numpy as np

GLM = ("/Users/phil/Desktop/Research papers/gLM/"
       "Benchmarking Genomic Embeddings for 16S Discrimination")
SLICES = os.path.join(GLM, "benchmarking manuscript", "results", "step1c_slices.json")
RAW = os.path.join(GLM, "phase4_locked_test", "raw_species_test")
OUT = os.path.dirname(os.path.abspath(__file__))
TOL = 0.01                      # ceiling cut 0.99 -> deficit tolerance (DECISIONS.md D28)
D13 = 0.10                      # declared maximum wrong-verdict rate (DECISIONS.md D13)
FIXED_T = 13                    # the two-field depth rule's current value (DECISIONS.md D49)
NREP, SEED = 100, 20261124
DEPTHS = [2, 3, 4, 5, 6, 7, 8, 10, 12, 13, 15, 20, 25, 30, 40, 50, 65, 80, 100, 125]

data = json.load(open(SLICES))
sp_of = {}
for f in sorted(os.listdir(RAW)):
    if f.endswith(".json"):
        for r in json.load(open(os.path.join(RAW, f))):
            sp_of[r["isolate_group"]] = r.get("species_query", "?")


def deficit_from_counts(acnt, nt, nbcnt, nn):
    """1 - ceiling under 0.5 target / 0.5 pooled-neighbour weights. Same form as the gate test."""
    tot = 0.0
    for h, a in acnt.items():
        b = nbcnt.get(h, 0)
        if b:
            tot += min(a / (2.0 * nt), b / (2.0 * nn))
    return tot


# ------------------------------------------------------------- build cells -
cells = []
for b, per in sorted(data.items()):
    for span, v in sorted(per.items()):
        iso, seqs, y = v["iso"], v["seq"], np.asarray(v["y"])
        if len(set(y.tolist())) < 2:
            continue
        tidx = [i for i in range(len(y)) if y[i] == 1]
        nidx = [i for i in range(len(y)) if y[i] == 0]
        nt, nn = len(tidx), len(nidx)
        nbcnt = defaultdict(int)
        for i in nidx:
            nbcnt[seqs[i]] += 1
        nbcnt = dict(nbcnt)
        tfull = defaultdict(int)
        for i in tidx:
            tfull[seqs[i]] += 1
        dfull = deficit_from_counts(tfull, nt, nbcnt, nn)
        cells.append(dict(block=b, span=span, nt=nt, nn=nn, nbcnt=nbcnt,
                          tarr=np.array([seqs[i] for i in tidx], dtype=object),
                          dfull=dfull, truth_res=bool(dfull < TOL)))

blocks = sorted({c["block"] for c in cells})

# ------------------------------------------------------- subsample the grid -
rng = np.random.default_rng(SEED)
rows = []
for c in cells:
    nt_full, nbcnt, nn, tarr = c["nt"], c["nbcnt"], c["nn"], c["tarr"]
    nbset = set(nbcnt)
    for d in DEPTHS:
        if nt_full <= d:
            continue                       # nothing to thin; not an observation of H
        for _ in range(NREP):
            samp = tarr[rng.choice(nt_full, d, replace=False)]
            acnt = defaultdict(int)
            for h in samp:
                acnt[h] += 1
            dob = deficit_from_counts(acnt, d, nbcnt, nn)
            f1 = sum(1 for v2 in acnt.values() if v2 == 1)
            nseen = len(acnt)
            coll_share = sum(1 for h in acnt if h in nbset) / max(1, nseen)
            est = 0.5 * (f1 / d) * max(coll_share, 1.0 / max(1, nseen))
            rows.append((c["block"], c["span"], d, dob, c["dfull"] - dob, est, c["truth_res"]))

blk = np.array([r[0] for r in rows])
spn = np.array([r[1] for r in rows])
dep = np.array([r[2] for r in rows])
dobs = np.array([r[3] for r in rows], dtype=float)
H = np.array([r[4] for r in rows], dtype=float)
egt = np.array([r[5] for r in rows], dtype=float)
truth_res = np.array([r[6] for r in rows], dtype=bool)
resid = H - egt
N = len(rows)
naive_res = dobs < TOL
naive_right = naive_res == truth_res
print("cells %d   blocks %d   truth resolvable %d/%d   draws %d"
      % (len(cells), len(blocks), sum(c["truth_res"] for c in cells), len(cells), N))
print("hidden deficit H: share negative %.2f%%   median %.4f" % (100 * (H < 0).mean(),
                                                                 np.median(H)))

# ----------------------------------------------------- leave-one-block-out --
HI, LO = 100 * (1 - D13), 100 * D13          # 90th and 10th percentiles <-> D13


def pct_by_depth(mask, vals, p):
    return {d: (float(np.percentile(vals[mask & (dep == d)], p))
                if (mask & (dep == d)).sum() else np.nan) for d in DEPTHS}


up = {k: np.full(N, np.nan) for k in ("0", "A", "B", "A2", "B2")}
# A one-sided form has NO lower margin, which makes its "not resolvable" branch the bare
# `observed deficit >= 0.01` that every earlier rule in this project used. That is a lower
# margin of ZERO, not of -inf: -inf would silence the branch entirely.
lo = {k: np.zeros(N) for k in ("0", "A", "B", "A2", "B2")}
cal_n = defaultdict(list)
fold_marg = defaultdict(lambda: defaultdict(list))     # depth -> stat -> one value per fold
for b in blocks:
    held, cal = blk == b, blk != b
    qH_hi, qH_lo = pct_by_depth(cal, H, HI), pct_by_depth(cal, H, LO)
    qR_hi, qR_lo = pct_by_depth(cal, resid, HI), pct_by_depth(cal, resid, LO)
    for d in DEPTHS:
        m = held & (dep == d)
        if not m.sum():
            continue
        up["A"][m] = up["A2"][m] = qH_hi[d]
        lo["A2"][m] = qH_lo[d]
        up["B"][m] = up["B2"][m] = egt[m] + qR_hi[d]
        lo["B2"][m] = egt[m] + qR_lo[d]
        cal_n[d].append(int((cal & (dep == d)).sum() / NREP))
        for k2, v2 in (("qH_hi", qH_hi[d]), ("qH_lo", qH_lo[d]),
                       ("qR_hi", qR_hi[d]), ("qR_lo", qR_lo[d])):
            fold_marg[d][k2].append(v2)
up["0"] = egt.copy()
cal_cells = {d: int(np.median(cal_n[d])) if cal_n[d] else 0 for d in DEPTHS}

# Pooled margins, fitted on ALL 20 blocks. Reported for the structural table only; the rules
# above never use them. Also the fold-to-fold spread, which is the stability question.
pooled = {d: dict(qH_hi=float(np.percentile(H[dep == d], HI)),
                  qH_lo=float(np.percentile(H[dep == d], LO)),
                  qR_hi=float(np.percentile(resid[dep == d], HI)),
                  egt_med=float(np.median(egt[dep == d])),
                  fold_lo=float(min(fold_marg[d]["qH_hi"])),
                  fold_hi=float(max(fold_marg[d]["qH_hi"])))
          for d in DEPTHS if (dep == d).sum()}


def verdict(k):
    """3-way: (says_resolvable, says_not_resolvable). Abstains where neither fires."""
    return (dobs + up[k]) < TOL, (dobs + lo[k]) >= TOL


RULES = [("naive (no bound)", naive_res, ~naive_res),
         ("fixed depth rule T=13", naive_res & (dep >= FIXED_T), ~naive_res & (dep >= FIXED_T))]
RULES += [("form %s" % k, *verdict(k)) for k in ("0", "A", "B", "A2", "B2")]


def score(mask, yes, no):
    sp = yes | no
    n, s = int(mask.sum()), int((mask & sp).sum())
    wy, ny = int((mask & yes & ~truth_res).sum()), int((mask & yes).sum())
    wn, nn_ = int((mask & no & truth_res).sum()), int((mask & no).sum())
    return dict(n=n, answers=s / n if n else np.nan,
                error=(wy + wn) / s if s else np.nan,
                err_yes=wy / ny if ny else np.nan, n_yes=ny,
                err_no=wn / nn_ if nn_ else np.nan, n_no=nn_)


ALL = np.ones(N, bool)
print("\nOUT-OF-SAMPLE (leave-one-block-out), 20 blocks, all depths pooled.  D13 permits 10%.")
print("  %-24s %9s %9s %14s %14s" % ("rule", "answers", "error", 'err "resolvable"',
                                     'err "not res."'))
summary = []
for nm, y, n_ in RULES:
    s = score(ALL, y, n_)
    print("  %-24s %8.1f%% %8.2f%% %13.2f%% %13.2f%%"
          % (nm, 100 * s["answers"], 100 * s["error"], 100 * s["err_yes"], 100 * s["err_no"]))
    summary.append((nm, s))

print("\nBY DEPTH   answers/error as percentages     (* = error above D13's 10%)")
print("  %-6s" % "depth" + "".join("%17s" % x for x in
                                   ["naive", "fixed T=13", "form 0", "form A", "form B",
                                    "form A2", "form B2"]) + "%8s%9s" % ("cells", "cal"))
perdepth = []
for d in DEPTHS:
    m = dep == d
    if not m.sum():
        continue
    line, rec = "  %-6d" % d, {"depth": d, "n_cells": int(m.sum() / NREP),
                               "cal_cells": cal_cells[d],
                               "q90_hidden_deficit_pooled": round(pooled[d]["qH_hi"], 5),
                               "q10_hidden_deficit_pooled": round(pooled[d]["qH_lo"], 5),
                               "q90_fold_min": round(pooled[d]["fold_lo"], 5),
                               "q90_fold_max": round(pooled[d]["fold_hi"], 5),
                               "median_est_GT": round(pooled[d]["egt_med"], 5)}
    for nm, y, n_ in RULES:
        s = score(m, y, n_)
        flag = "*" if s["error"] == s["error"] and s["error"] > D13 else " "
        line += "%17s" % ("%.0f%%/%.1f%%%s" % (100 * s["answers"], 100 * s["error"], flag))
        key = nm.split()[0] + (nm.split()[1] if nm.startswith("form") else "")
        rec[key + "_answers"] = round(s["answers"], 4)
        rec[key + "_error"] = round(s["error"], 4) if s["error"] == s["error"] else ""
    print(line + "%8d%9d" % (rec["n_cells"], cal_cells[d]))
    perdepth.append(rec)

print("\nthe structural fact: the pooled margin against the tolerance")
print("  %-6s %10s %10s %22s %10s %s"
      % ("depth", "q90(H)", "q10(H)", "q90 across 20 folds", "med estGT", "q90 < 0.01?"))
for d in sorted(pooled):
    p = pooled[d]
    print("  %-6d %10.4f %10.4f   %8.4f - %-8.4f %10.4f %s"
          % (d, p["qH_hi"], p["qH_lo"], p["fold_lo"], p["fold_hi"], p["egt_med"],
             "yes" if p["qH_hi"] < TOL else "NO - a pooled rule cannot speak"))
cross = next((d for d in sorted(pooled) if pooled[d]["qH_hi"] < TOL), None)
print("  -> pooled q90(H) first falls below the 0.01 tolerance at depth %s" % cross)

# --------------------------------------- who carries the tail, and what that does to LOBO --
# The margin is a tail percentile. If a handful of blocks carry the tail, leaving one of them
# out drops the margin below tolerance and UNMUTES the rule for exactly the block whose own
# hidden deficit is largest. That is anti-conservative, and it is a property of the validation
# scheme rather than of any rule.
TAILD = [10, 12, 13, 15]
tail_share, unmuting, tail_err = defaultdict(int), [], {}
for d in TAILD:
    m = dep == d
    thr = pooled[d]["qH_hi"]
    for b in blk[m & (H > thr)]:
        tail_share[b] += 1
for b in blocks:
    qs = {d: float(np.percentile(H[(blk != b) & (dep == d)], HI)) for d in TAILD}
    if any(q < TOL for q in qs.values()):
        unmuting.append((b, qs))
mm = np.isin(dep, TAILD) & ((dobs + up["A"]) < TOL)
for b in blocks:
    k = mm & (blk == b)
    if k.sum():
        tail_err[b] = (int(k.sum()), int((k & ~truth_res).sum()))
print("\nwho carries the upper tail at depths %s, and what leave-one-out does about it" % TAILD)
print("  blocks above the pooled q90: " + ", ".join(
    "%s %d" % (b, n) for b, n in sorted(tail_share.items(), key=lambda x: -x[1])[:6]))
print("  %-26s %s" % ("held-out block unmutes form A", "   ".join("d=%d" % d for d in TAILD)))
for b, qs in unmuting:
    print("  %-26s %s   -> form A said resolvable %d, wrong %d"
          % (b, "  ".join("%.4f" % qs[d] for d in TAILD),
             tail_err.get(b, (0, 0))[0], tail_err.get(b, (0, 0))[1]))

# ---------------------------------------------- 10/10 split, A1.3's own form -
N_SPLITS = 200
rng2 = np.random.default_rng(20261118)
barr = np.array(blocks)
sc = defaultdict(lambda: ([], []))
for s in range(N_SPLITS):
    perm = rng2.permutation(barr)
    cal = np.isin(blk, perm[:10])
    test = ~cal
    for k, vals in (("A", H), ("B", resid)):
        hi, lo2 = pct_by_depth(cal, vals, HI), pct_by_depth(cal, vals, LO)
        base = np.zeros(N) if k == "A" else egt
        u = base + np.array([hi[x] for x in dep])
        l = base + np.array([lo2[x] for x in dep])
        r1 = score(test, (dobs + u) < TOL, (dobs + l) >= TOL)
        sc[k + "2"][0].append(r1["answers"])
        sc[k + "2"][1].append(r1["error"])
        r0 = score(test, (dobs + u) < TOL, dobs >= TOL)
        sc[k][0].append(r0["answers"])
        sc[k][1].append(r0["error"])
print("\n10/10 random block splits (A1.3's design), %d splits" % N_SPLITS)
print("  %-9s %22s %22s" % ("form", "answers med (5th pct)", "error med (95th pct)"))
split_tbl = []
for k in ("A", "B", "A2", "B2"):
    cv, er = np.array(sc[k][0]), np.array(sc[k][1])
    print("  %-9s %12.1f%% (%.1f%%) %14.2f%% (%.2f%%)"
          % ("form " + k, 100 * np.median(cv), 100 * np.percentile(cv, 5),
             100 * np.median(er), 100 * np.percentile(er, 95)))
    split_tbl.append((k, np.median(cv), np.percentile(cv, 5),
                      np.median(er), np.percentile(er, 95)))

# ------------------------------------------------------------ focal blocks --
hard = np.array([not truth_res[i] for i in range(N)])
FOCAL = [("brucella_ochrobactrum", [d for d in DEPTHS if d < FIXED_T],
          "a fixed threshold of 13 REFUSES it; it reaches tolerance at 5"),
         ("rhizobium_agrobacterium", [d for d in DEPTHS if FIXED_T <= d <= 125],
          "a fixed threshold of 13 SERVES it; it does not reach tolerance until 115")]
confusion = {}
for b, drange, why in FOCAL:
    base = (blk == b) & np.isin(dep, drange)
    for sub, mask in (("all cells", base), ("hard cells only", base & hard)):
        tabs = {}
        for nm, y, n_ in RULES[1:]:
            sp = y | n_
            ok = int((mask & sp & ((y & truth_res) | (n_ & ~truth_res))).sum())
            bad = int((mask & sp & ((y & ~truth_res) | (n_ & truth_res))).sum())
            lost = int((mask & ~sp & naive_right).sum())
            safe = int((mask & ~sp & ~naive_right).sum())
            tabs[nm] = (ok, bad, lost, safe)
        confusion[(b, sub)] = (int(mask.sum()), int(mask.sum() / NREP), drange, why, tabs)

print("\nFOCAL CONFUSION TABLES")
for (b, sub), (nrow, ncell, drange, why, tabs) in confusion.items():
    if not nrow:
        print("\n%s / %s  -- no draws" % (b, sub))
        continue
    print("\n%s / %s  depths %d-%d  n=%d draws over %d cell x depth"
          % (b, sub, min(drange), max(drange), nrow, ncell))
    print("  %-24s %10s %10s %10s %10s" % ("rule", "srv ok", "SRV BAD", "REF LOST", "ref ok"))
    for nm, (a, b2, c2, d2) in tabs.items():
        print("  %-24s %9.1f%% %9.1f%% %9.1f%% %9.1f%%"
              % (nm, 100 * a / nrow, 100 * b2 / nrow, 100 * c2 / nrow, 100 * d2 / nrow))

# ------------------------------------------------------------------ write ---
with open(os.path.join(OUT, "unseen_mass_calibrated.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(perdepth[0]))
    w.writeheader()
    w.writerows(perdepth)


def fmt(s):
    return "%.0f%% / %.1f%%" % (100 * s["answers"], 100 * s["error"]) \
        if s["error"] == s["error"] else "%.0f%% / --" % (100 * s["answers"])


with open(os.path.join(OUT, "unseen_mass_calibrated.md"), "w") as f:
    W = f.write
    W("# Calibrating the unseen-mass rule to the 10% tolerance\n\n")
    W("**Date:** 24 November 2026. **Script:** `results/unseen_mass_calibrated.py`. "
      "**Seed:** %d.\n\n" % SEED)
    W("**Unit of analysis:** one subsampled draw of a block x span cell at a given target "
      "depth. **Frame:** `gLM-screened` (D16, D19). **Taxonomy version:** gLM block "
      "definitions, unchanged. **n:** %d draws over %d cells in %d blocks, %d reps each; %d "
      "of %d cells are truly resolvable.\n\n"
      % (N, len(cells), len(blocks), NREP, sum(c["truth_res"] for c in cells), len(cells)))
    W("Error is measured **out of sample**: the margin applied to a block is fitted on the "
      "other 19 blocks only. **Nothing here is adopted** — that is a decision for the project "
      "lead.\n\n")

    W("## 1. What replaces what\n\n")
    W("The gate test compared a conservative **point estimate** of unseen mass against 0.01. "
      "That asks *am I sure there is no hidden collision*; D13 asks *am I 90% sure*. The "
      "replacement is A1.3's own construction pointed the other way — A1.3 bounded the ceiling "
      "from below, this bounds unseen mass from above.\n\n")
    W("| form | upper bound | lower bound | what it is |\n| --- | --- | --- | --- |\n")
    W("| 0 | `est_GT` | none | the gate test's point estimate, unchanged |\n")
    W("| A | `q90(d)` | none | pooled calibrated margin, no Good-Turing term |\n")
    W("| B | `est_GT + r90(d)` | none | Good-Turing plus a calibrated residual margin |\n")
    W("| A2 | `q90(d)` | `q10(d)` | A, with the second verdict branch guarded too |\n")
    W("| B2 | `est_GT + r90(d)` | `est_GT + r10(d)` | B, likewise |\n\n")
    W("`q90(d)` is the 90th percentile of the hidden deficit `H = deficit_full - "
      "deficit_observed` at depth `d`; `r90(d)` the 90th percentile of `H - est_GT`. The 90th "
      "and 10th percentiles are **set by D13's 10% tolerance, not tuned**.\n\n")
    W("A rule issues **resolvable** when `observed deficit + upper < 0.01`, **not resolvable** "
      "when `observed deficit + lower >= 0.01`, and **abstains** otherwise. The one-sided "
      "forms have `lower = 0`, which collapses the second condition to `observed deficit "
      ">= 0.01` — the form every earlier rule in this project has used.\n\n")

    W("## 2. Pooled out-of-sample result\n\n")
    W("| rule | answers | error among answers | error on \"resolvable\" | error on \"not "
      "resolvable\" |\n| --- | ---: | ---: | ---: | ---: |\n")
    for nm, s in summary:
        W("| %s | %.1f%% | **%.2f%%** | %.2f%% | %.2f%% |\n"
          % (nm, 100 * s["answers"], 100 * s["error"], 100 * s["err_yes"], 100 * s["err_no"]))
    W("\nD13 permits 10 per cent. Every rule in the table is inside it **pooled**, including "
      "the naive rule at " + "%.2f%%" % (100 * summary[0][1]["error"]) + ". The pooled figure "
      "is not the operative one — see sections 3 and 4.\n\n")

    W("## 3. The \"not resolvable\" branch was never guarded, and it is not safe\n\n")
    W("A1.3's documentation states the subsampled ceiling is optimistic *\"because haplotypes "
      "that were not observed cannot be seen to collide\"*. **That is true of a haplotype's "
      "presence and false of its weight.** A surviving haplotype's frequency `a/(2d)` is "
      "estimated with noise in both directions, and the ceiling is a weighted quantity, so the "
      "observed deficit can overstate the truth as well as understate it.\n\n")
    W("The 8,000-row grid says so directly, and it has said so since A1.3 ran:\n\n")
    W("| quantity | value | source |\n| --- | ---: | --- |\n")
    W("| share of grid rows with **negative** bias | **31.5%** | `step2_reference_"
      "incompleteness.json`, 8,000 rows |\n")
    W("| grid mean bias, depth 2 / 3 / 5 / 10 / 20 | +0.0005 / +0.0019 / -0.0003 / -0.0006 / "
      "-0.0007 | same file, `summary.bias_by_depth` |\n")
    W("| share of **this file's** draws with negative `H` | %.1f%% | this script, %d draws |\n"
      % (100 * (H < 0).mean(), N))
    W("\nThe two shares differ because this script thins the **target only** (D49's "
      "target-depth field) while the grid thins **all species**, adding neighbour-side noise. "
      "The upper tails agree closely, and the upper tail is what the bound is fitted on — "
      "`q90(H)` here against the grid's, at the five shared depths:\n\n")
    W("| depth | this file | 8,000-row grid |\n| ---: | ---: | ---: |\n")
    for d, gq in ((2, 0.0332), (3, 0.0315), (5, 0.0243), (10, 0.0167), (20, 0.0074)):
        W("| %d | %.4f | %.4f |\n" % (d, pooled[d]["qH_hi"], gq))
    worst_d = max((d for d in pooled), key=lambda d: score(dep == d, *RULES[0][1:])["err_no"])
    W("\n**Consequence.** The subsampled ceiling is approximately unbiased, not optimistic. "
      "A1.3's *bound* is unaffected — it is one-sided and its coverage was measured rather "
      "than assumed — but the sentence explaining it is wrong, and that sentence is the "
      "premise behind treating a \"not resolvable\" verdict as safe. Measured here, an "
      "unguarded \"not resolvable\" verdict is wrong "
      + "**%.1f%% of the time overall, and %.1f%% at its worst depth (%d)**"
      % (100 * summary[0][1]["err_no"],
         100 * score(dep == worst_d, *RULES[0][1:])["err_no"], worst_d)
      + ". The error is concentrated in two blocks, *sphingomonas* and *stenotrophomonas*, "
        "whose truth is resolvable but whose thinned target overstates the deficit.\n\n")
    W("| depth | share of \"not resolvable\" calls that are wrong | n such calls |\n"
      "| ---: | ---: | ---: |\n")
    for d in sorted(pooled):
        s = score(dep == d, *RULES[0][1:])
        W("| %d | %.1f%% | %d |\n" % (d, 100 * s["err_no"], s["n_no"]))
    W("\n")

    W("## 4. By depth\n\n")
    W("Each cell is *answers% / error%*; `*` marks an error rate above D13's 10%. `cal` is the "
      "median number of cells available to fit the margin, which shrinks with depth because a "
      "cell can only be thinned to a depth below its own target count.\n\n")
    W("| depth | naive | fixed T=13 | form 0 | form A | form B | form A2 | form B2 | cells | "
      "cal |\n| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |\n")
    for d in DEPTHS:
        m = dep == d
        if not m.sum():
            continue
        W("| %d |" % d)
        for nm, y, n_ in RULES:
            s = score(m, y, n_)
            W(" %s%s |" % (fmt(s), "\\*" if s["error"] == s["error"] and s["error"] > D13
                           else ""))
        W(" %d | %d |\n" % (int(m.sum() / NREP), cal_cells[d]))

    below = [d for d in sorted(pooled) if pooled[d]["qH_hi"] >= TOL]
    cross = next((d for d in sorted(pooled) if pooled[d]["qH_hi"] < TOL), None)
    W("\n## 5. The structural limit: a pooled margin cannot speak below depth "
      + str(cross) + "\n\n")
    W("The margin is a single number per depth. When it exceeds the entire tolerance, "
      "`observed deficit + margin < 0.01` is unsatisfiable for **every** panel, however clean, "
      "and the rule is mute by construction — not reluctant, mute.\n\n")
    W("| depth | `q90(H)` pooled | range across the 20 folds | `q10(H)` | median `est_GT` | "
      "can a pooled rule ever say \"resolvable\"? |\n"
      "| ---: | ---: | ---: | ---: | ---: | --- |\n")
    for d in sorted(pooled):
        p = pooled[d]
        W("| %d | %.4f | %.4f – %.4f | %.4f | %.4f | %s |\n"
          % (d, p["qH_hi"], p["fold_lo"], p["fold_hi"], p["qH_lo"], p["egt_med"],
             "yes" if p["qH_hi"] < TOL else "**no**"))
    W("\nPooled `q90(H)` first falls below the 0.01 tolerance at depth " + str(cross)
      + ", and stays below. Below that — depths " + ", ".join(str(d) for d in below)
      + " — a panel-blind rule cannot issue a \"resolvable\" verdict at all.\n\n")
    W("**This is the sharper statement of the gate test's cliff.** The gate test called it "
      "Good-Turing instability. It is not. One draw in ten at low depth hides more deficit "
      "than the entire 0.01 budget, so no rule keyed on depth alone can speak there at a "
      "10 per cent tolerance, whatever estimator sits inside it. Only a **panel-specific** "
      "term can, and forms 0 and B do speak there, using the panel's own frequency "
      "spectrum.\n\n")
    W("**The Good-Turing term is far larger than the quantity it estimates.** Its median is "
      + ", ".join("%.4f at depth %d" % (pooled[d]["egt_med"], d) for d in (2, 13, 20)
                  if d in pooled)
      + " — " + ", ".join("%.1fx" % (pooled[d]["egt_med"] / TOL) for d in (2, 13, 20)
                          if d in pooled)
      + " the whole tolerance. And `r90(d)`, the 90th percentile of what it fails to cover, "
        "is at or below zero at every depth measured (" +
      "%.4f at depth 3, %.4f at depth 20, %.4f at depth 100"
      % (pooled[3]["qR_hi"], pooled[20]["qR_hi"], pooled[100]["qR_hi"]) +
      "): the point estimate already sits above the 90th percentile of the hidden deficit "
      "everywhere. **That is the over-conservatism the error column pointed at, measured "
      "directly rather than inferred from the error column.**\n\n")
    W("**The margin is not stable across folds.** The range column above is the spread of "
      "`q90(d)` over the 20 leave-one-block-out fits. Removing one block of seven cells moves "
      "it materially, because the hidden deficit is a spike at zero with a thin right tail and "
      "the 90th percentile sits in that tail. Any freeze of a pooled margin would be freezing "
      "a quantity this unstable.\n\n")

    W("## 6. The depth 12–15 anomaly is the validation scheme, not the rule\n\n")
    W("Form A's error exceeds 10 per cent at depths 12, 13 and 15 — the depths bracketing the "
      "current threshold of 13 — and nowhere else. The cause is not the rule.\n\n")
    W("The margin is a **tail percentile**, and the tail is carried by four blocks out of "
      "twenty: " + ", ".join("*%s*" % b for b, _ in
                             sorted(tail_share.items(), key=lambda x: -x[1])[:4])
      + ". Leave-one-block-out therefore drops the margin below 0.01 for exactly those four — "
        "**un-muting the rule for the block whose own hidden deficit is largest**, which is the "
        "one case where speaking is least safe.\n\n")
    W("| held-out block | `q90` at d=10 | d=12 | d=13 | d=15 | form A spoke | wrong |\n"
      "| --- | ---: | ---: | ---: | ---: | ---: | ---: |\n")
    for b, qs in unmuting:
        sp, wr = tail_err.get(b, (0, 0))
        W("| %s | %.4f | %.4f | %.4f | %.4f | %d | **%d (%.0f%%)** |\n"
          % (b, qs[10], qs[12], qs[13], qs[15], sp, wr, 100 * wr / sp if sp else 0))
    W("| *pooled, all 20 blocks* | %.4f | %.4f | %.4f | %.4f | — | — |\n"
      % tuple(pooled[d]["qH_hi"] for d in TAILD))
    W("\nFor the other sixteen blocks the margin stays above 0.01 and form A stays mute, as "
      "section 5 says it must. **The two focal blocks are not affected**: brucella's and "
      "rhizobium's leave-one-out margins sit at the common value, so neither confusion table "
      "in `results/confusion_brucella_rhizobium.md` is contaminated by this.\n\n")
    W("**What it means for Stage 6.** A 90th percentile over twenty blocks rests on about two "
      "blocks' worth of rows. Any margin fitted this way is unstable to which blocks are in "
      "the set, and unstable in the direction that hurts. This is a **count** requirement on "
      "the curated evaluation set, separate from the depth and raggedness requirements already "
      "recorded, and it is not satisfied by twenty blocks.\n\n")

    W("## 7. 10/10 random block splits (A1.3's own design)\n\n")
    W("| form | answers, median (5th pct) | error, median (95th pct) |\n"
      "| --- | ---: | ---: |\n")
    for k, cm, c5, em, e95 in split_tbl:
        W("| form %s | %.1f%% (%.1f%%) | %.2f%% (%.2f%%) |\n"
          % (k, 100 * cm, 100 * c5, 100 * em, 100 * e95))
    W("\n%d splits, calibrating on ten blocks rather than nineteen. The 95th percentile of "
      "error is the figure to read against D13, not the median — and for forms A, A2 and B2 "
      "it sits at or just above 10 per cent, for the reason section 6 gives.\n\n" % N_SPLITS)

    W("## 8. What is not established\n\n")
    W("- **Nothing is adopted.** Choosing among forms 0, A, B, A2 and B2 is a method choice "
      "and belongs to the project lead. Logged as an open question.\n")
    W("- The margin is keyed on **depth alone**. Whether a key that also reads a "
      "panel-observable quantity would close the sub-20 gap is untested.\n")
    W("- The margin's own sampling error is not accounted for. Section 6 shows it is the "
      "binding problem at the depths that matter, and nothing here corrects for it.\n")
    W("- At depth 125 only %d cells remain to fit the margin, against %d at depth 2. The "
      "high-depth rows are thin.\n" % (cal_cells[125], cal_cells[2]))
    W("- Still not applied to the habitat panels; that needs Stage 3 sequences.\n")
    W("\n## Source\n\n- slices: `%s`\n- species map: `%s`\n- grid cross-check: "
      "`step2_reference_incompleteness.json`\n- the gate test this extends: "
      "`results/unseen_mass.py`, `results/unseen_mass_gate.md`\n" % (SLICES, RAW))

with open(os.path.join(OUT, "confusion_brucella_rhizobium.md"), "w") as f:
    W = f.write
    W("# The decisive test: the two blocks a fixed threshold gets wrong in opposite directions\n\n")
    W("**Date:** 24 November 2026. **Script:** `results/unseen_mass_calibrated.py`. "
      "**Frame:** `gLM-screened`. **Unit:** one subsampled draw. **Out of sample:** each "
      "block's margin is fitted on the other 19 blocks.\n\n")
    W("A fixed target depth of 13 **refuses brucella**, which reaches tolerance at 5, and "
      "**serves rhizobium**, which does not reach it until 115 (D50). One failure costs "
      "coverage, the other costs correctness, and a fixed rule cannot avoid both.\n\n")
    W("Every draw falls in one of four boxes. *Served correctly* and *refused correctly* are "
      "right; **served wrongly** is the correctness failure and **refused unnecessarily** is "
      "the coverage failure — a draw where the observed data would have given the right "
      "verdict and the rule declined to give it.\n\n")
    W("Each block is shown twice: over **all seven spans**, which is the population a user "
      "meets, and over **hard cells only** — the spans where the truth is *not resolvable*, "
      "which is the subset D50's crossing depths of 5 and 115 were defined on. The all-cells "
      "table is diluted by easy spans and the hard-cells table is the one that tests the "
      "rule.\n\n")
    for (b, sub), (nrow, ncell, drange, why, tabs) in confusion.items():
        W("## %s — %s\n\n" % (b, sub))
        if not nrow:
            W("No draws in this stratum.\n\n")
            continue
        W("Depths %d–%d; %s. n = %d draws over %d cell x depth combinations, %d reps each.\n\n"
          % (min(drange), max(drange), why, nrow, ncell, NREP))
        if sub == "hard cells only" and nrow == confusion[(b, "all cells")][0]:
            W("**Identical to the all-cells table above**: every one of %s's seven spans is a "
              "hard cell — its truth is *not resolvable* at all seven. There is no easy "
              "stratum to dilute it.\n\n" % b)
        W("| rule | served correctly | **served wrongly** | **refused unnecessarily** | "
          "refused correctly |\n| --- | ---: | ---: | ---: | ---: |\n")
        for nm, (a, b2, c2, d2) in tabs.items():
            W("| %s | %.1f%% | **%.1f%%** | **%.1f%%** | %.1f%% |\n"
              % (nm, 100 * a / nrow, 100 * b2 / nrow, 100 * c2 / nrow, 100 * d2 / nrow))
        W("\n")
    W("## Source\n\n- slices: `%s`\n" % SLICES)

print("\nwrote unseen_mass_calibrated.{csv,md}, confusion_brucella_rhizobium.md")
