"""Extend the target-thinning curve beyond depth 20.

The grid stopped at 20 on the belief that blocks had median depth 24. That figure was the
per-panel MINIMUM from A1.1; the per-species depth is median 76, and all 20 targets have at
least 20 isolates with a median of 106. The grid can therefore be extended, and the target
curve — still 0.1611 and falling at depth 20 — may cross the 10% tolerance inside the
achievable range.

Only the TARGET is thinned, since that is the curve in question. Neighbours stay at full depth.
"""
import json, os
from collections import defaultdict
import numpy as np

GLM = ("/Users/phil/Desktop/Research papers/gLM/"
       "Benchmarking Genomic Embeddings for 16S Discrimination")
SPANS = ["V4", "A_V4_515F_806R", "A_V3V4_341F_806R", "A_V1V3_27F_534R"]
DEPTHS = [2, 3, 5, 10, 20, 30, 40, 50, 70, 100]
N_REP, RESOLVABLE, SEED = 40, 0.99, 20261124


def ceiling_bal(seqs, y):
    y = np.asarray(y)
    n_t, n_n = int((y == 1).sum()), int((y == 0).sum())
    if not n_t or not n_n: return float("nan")
    c = defaultdict(lambda: [0, 0])
    for s, lab in zip(seqs, y): c[s][0 if lab == 1 else 1] += 1
    return sum(max(a / (2 * n_t), b / (2 * n_n)) for a, b in c.values())


data = json.load(open(os.path.join(GLM, "benchmarking manuscript", "results", "step1c_slices.json")))
sp_of = {}
raw = os.path.join(GLM, "phase4_locked_test", "raw_species_test")
for f in sorted(os.listdir(raw)):
    if f.endswith(".json"):
        for r in json.load(open(os.path.join(raw, f))):
            sp_of[r["isolate_group"]] = r.get("species_query", "?")

rng = np.random.default_rng(SEED)
res = defaultdict(lambda: [0, 0])
for b, per in sorted(data.items()):
    for span in SPANS:
        v = per.get(span)
        if not v: continue
        iso, seqs, y = v["iso"], v["seq"], np.array(v["y"])
        if len(set(y.tolist())) < 2: continue
        full = ceiling_bal(seqs, y)
        if full >= RESOLVABLE: continue          # no collision to hide
        by_sp = defaultdict(list)
        for i, g in enumerate(iso): by_sp[sp_of.get(g, "?")].append(i)
        tgt = [s for s in by_sp if y[by_sp[s][0]] == 1]
        if not tgt: continue
        t = tgt[0]; nt = len(by_sp[t])
        for d in DEPTHS:
            if nt < d: continue                  # only where the target supports the depth
            for _ in range(N_REP):
                keep = []
                for s_, ix in by_sp.items():
                    keep.extend(rng.choice(ix, d, replace=False).tolist() if s_ == t and len(ix) > d else ix)
                ys = y[keep]
                if len(set(ys.tolist())) < 2: continue
                naive = ceiling_bal([seqs[i] for i in keep], ys)
                res[d][0] += int(naive >= RESOLVABLE)   # wrong call
                res[d][1] += 1

print("TARGET-THINNING CURVE, extended. truth-not-resolvable evaluations only.\n")
print("  %-8s %10s %12s %14s" % ("depth", "n", "wrong rate", "clears 10%?"))
prev = None
for d in DEPTHS:
    w, n = res[d]
    if not n: continue
    r = w / n
    print("  %-8d %10d %12.4f %14s" % (d, n, r, "YES" if r < 0.10 else "no"))
    prev = (d, r)
hits = [(d, res[d][0] / res[d][1]) for d in DEPTHS if res[d][1] and res[d][0] / res[d][1] < 0.10]
print()
if hits:
    print("  TARGET CURVE CROSSES 10%% AT DEPTH %d." % hits[0][0])
    print("  -> the target threshold IS derivable from data in hand; it need not wait for Stage 6.")
else:
    print("  the target curve does not reach 10%% even at the extended depths.")
    print("  -> the target threshold is not derivable here and must wait for Stage 6.")
