"""Gate test: does an unseen-collision-mass estimator reproduce the four observed crossings?

The ceiling turns at 0.99, so the verdict depends on total collision DEFICIT against a 0.01
tolerance, not on how many collisions are hidden. This tests whether a rule that estimates
unseen deficit from the sample alone - which is all a user has - beats the fixed-threshold
rule, and whether it reproduces the per-block crossings of about 5, 8, 27 and 115.

Rule under test: call resolvable only when observed deficit + estimated unseen deficit < 0.01.
Unseen mass is estimated by Good-Turing on the target's sampled haplotype frequencies, f1/d,
scaled by the target's half of the balanced weight and by the share of seen haplotypes that
are colliding.
"""
import json, os
from collections import defaultdict
import numpy as np

GLM = ("/Users/phil/Desktop/Research papers/gLM/"
       "Benchmarking Genomic Embeddings for 16S Discrimination")
SPANS = ["V4", "A_V4_515F_806R", "A_V3V4_341F_806R", "A_V1V3_27F_534R"]
COHORT = {"brucella_ochrobactrum", "proteus_morganellaceae",
          "rhizobium_agrobacterium", "streptomyces"}
NREP, SEED = 200, 20261124
TOL = 0.01

data = json.load(open(os.path.join(GLM, "benchmarking manuscript", "results", "step1c_slices.json")))
sp_of = {}
raw = os.path.join(GLM, "phase4_locked_test", "raw_species_test")
for f in sorted(os.listdir(raw)):
    if f.endswith(".json"):
        for r in json.load(open(os.path.join(raw, f))):
            sp_of[r["isolate_group"]] = r.get("species_query", "?")


def deficit(seqs, y):
    """1 - ceiling, under species-balanced weights."""
    y = np.asarray(y)
    nt, nn = int((y == 1).sum()), int((y == 0).sum())
    if not nt or not nn: return float("nan")
    c = defaultdict(lambda: [0, 0])
    for s, l in zip(seqs, y): c[s][0 if l == 1 else 1] += 1
    return sum(min(a / (2 * nt), b / (2 * nn)) for a, b in c.values())


cells = []
for b, per in sorted(data.items()):
    if b not in COHORT: continue
    for span in SPANS:
        v = per.get(span)
        if not v: continue
        iso, seqs, y = v["iso"], v["seq"], np.array(v["y"])
        if len(set(y.tolist())) < 2: continue
        if deficit(seqs, y) <= 1 - 0.99: continue       # truth is resolvable
        by = defaultdict(list)
        for i, g in enumerate(iso): by[sp_of.get(g, "?")].append(i)
        tg = [s for s in by if y[by[s][0]] == 1]
        if not tg or len(by[tg[0]]) < 100: continue
        cells.append((b, span, iso, seqs, y, by, tg[0]))

rng = np.random.default_rng(SEED)
DEPTHS = list(range(5, 131, 5))
res = defaultdict(lambda: defaultdict(lambda: [0, 0, 0]))   # block -> depth -> [naive, est, n]
for b, span, iso, seqs, y, by, t in cells:
    for d in DEPTHS:
        for _ in range(NREP):
            keep = []
            for s_, ix in by.items():
                keep.extend(rng.choice(ix, d, replace=False).tolist() if s_ == t and len(ix) > d else ix)
            ys = y[keep]; ss = [seqs[i] for i in keep]
            if len(set(ys.tolist())) < 2: continue
            dobs = deficit(ss, ys)
            # Good-Turing unseen mass on the target's sampled haplotypes
            tseq = [ss[i] for i in range(len(ss)) if ys[i] == 1]
            cnt = defaultdict(int)
            for s in tseq: cnt[s] += 1
            f1 = sum(1 for v2 in cnt.values() if v2 == 1)
            unseen_frac = f1 / max(1, len(tseq))
            coll_share = (sum(1 for s in set(tseq) if s in {x for j, x in enumerate(ss) if ys[j] == 0})
                          / max(1, len(set(tseq))))
            est_unseen = 0.5 * unseen_frac * max(coll_share, 1.0 / max(1, len(set(tseq))))
            r = res[b][d]
            r[0] += int(dobs < TOL)                      # naive: wrong call
            r[1] += int(dobs + est_unseen < TOL)         # estimator rule: wrong call
            r[2] += 1

OBS = {"brucella_ochrobactrum": 5, "proteus_morganellaceae": 8,
       "streptomyces": 27, "rhizobium_agrobacterium": 115}
print("GATE TEST - does the unseen-mass rule reproduce the observed crossings?\n")
print("  %-26s %12s %14s %14s" % ("block", "observed", "naive rule", "estimator rule"))
for b in sorted(OBS):
    cn = ce = None
    for d in DEPTHS:
        n, e, tot = res[b][d]
        if tot == 0: continue
        if cn is None and n / tot < 0.10: cn = d
        if ce is None and e / tot < 0.10: ce = d
    print("  %-26s %12d %14s %14s" % (b, OBS[b], cn or ">130", ce or ">130"))
print()
print("  naive = call resolvable when observed deficit < 0.01 (what the grid measures)")
print("  estimator = call resolvable when observed + estimated unseen < 0.01")
