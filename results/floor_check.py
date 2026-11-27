"""Is the 0.065 floor a depth artefact or structural?

The question: among collisions still MISSED at depth 20, do they sit on haplotypes carried by
only one or two isolates? If they do, the floor does not vanish with deeper panels, because a
collision riding on a singleton is missed at roughly the subsampling rate however deep the
reference is. If instead the missed collisions sit on common haplotypes, the floor is a depth
artefact and deeper panels remove it.
"""
import json, os
from collections import Counter, defaultdict
import numpy as np

GLM = ("/Users/phil/Desktop/Research papers/gLM/"
       "Benchmarking Genomic Embeddings for 16S Discrimination")
data = json.load(open(os.path.join(GLM, "benchmarking manuscript", "results", "step1c_slices.json")))
sp_of = {}
raw = os.path.join(GLM, "phase4_locked_test", "raw_species_test")
for f in sorted(os.listdir(raw)):
    if f.endswith(".json"):
        for r in json.load(open(os.path.join(raw, f))):
            sp_of[r["isolate_group"]] = r.get("species_query", "?")

SPANS = ["V4", "A_V4_515F_806R", "A_V3V4_341F_806R", "A_V1V3_27F_534R"]
rng = np.random.default_rng(20261124)
DEPTH, NREP = 20, 40

missed_freqs, seen_freqs, n_coll, n_missed = [], [], 0, 0
for b, per in sorted(data.items()):
    for span in SPANS:
        v = per.get(span)
        if not v: continue
        iso, seqs, y = v["iso"], v["seq"], np.array(v["y"])
        if len(set(y.tolist())) < 2: continue
        # the true colliding haplotypes: carried by both a target and a neighbour isolate
        by_hap = defaultdict(set)
        for s, lab in zip(seqs, y):
            by_hap[s].add(int(lab))
        colliding = {h for h, labs in by_hap.items() if len(labs) > 1}
        if not colliding: continue
        freq = Counter(seqs)
        by_sp = defaultdict(list)
        for i, g in enumerate(iso):
            by_sp[sp_of.get(g, "?")].append(i)
        for h in colliding:
            n_coll += 1
            miss = 0
            for _ in range(NREP):
                keep = []
                for s_, ix in by_sp.items():
                    keep.extend(ix if len(ix) <= DEPTH else rng.choice(ix, DEPTH, replace=False).tolist())
                sub = {seqs[i] for i in keep}
                labs = {int(y[i]) for i in keep if seqs[i] == h}
                if len(labs) < 2: miss += 1      # collision not visible in the subsample
            rate = miss / NREP
            if rate > 0.5:
                n_missed += 1; missed_freqs.append(freq[h])
            else:
                seen_freqs.append(freq[h])

print("colliding haplotypes examined: %d across %d blocks" % (n_coll, len(data)))
print("still missed at depth %d in >50%% of replicates: %d (%.1f%%)\n"
      % (DEPTH, n_missed, 100*n_missed/n_coll if n_coll else 0))
for lab, v in (("MISSED at depth 20", missed_freqs), ("recovered at depth 20", seen_freqs)):
    if v:
        a = np.array(v)
        print("%-24s n=%4d  median observations %4.0f  carried by 1-2 isolates: %5.1f%%"
              % (lab, len(a), np.median(a), 100*np.mean(a <= 2)))
if missed_freqs and seen_freqs:
    m, s = np.array(missed_freqs), np.array(seen_freqs)
    print("\nshare on singleton or doubleton haplotypes: missed %.1f%%, recovered %.1f%%"
          % (100*np.mean(m <= 2), 100*np.mean(s <= 2)))
