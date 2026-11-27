import json, numpy as np
d=json.load(open("/tmp/asm_levels.json"))
ok={k:v for k,v in d.items() if all(v[x] is not None for x in ("complete","any_level","chromosome_or_better"))}
def arr(k): return np.array([v[k] for v in ok.values()])
C,CH,A,S = arr("complete"), arr("chromosome_or_better"), arr("any_level"), arr("deposits_16S")
print(f"species: {len(ok)}/{len(d)}\n")
print(f"{'source':>26}{'median':>9}{'Q1':>6}{'Q3':>7}{'zero':>7}")
for lab,x in (("complete genomes",C),("complete + chromosome",CH),("any assembly level",A),("16S deposits",S)):
    print(f"{lab:>26}{np.median(x):>9.0f}{np.percentile(x,25):>6.0f}{np.percentile(x,75):>7.0f}{(x==0).sum():>7}")
print(f"\n{'threshold':>11}{'error':>8}{'complete':>11}{'+chrom':>9}{'any level':>12}{'16S dep':>10}")
for t,e in ((5,'15%'),(12,'10%'),(20,'~8%'),(63,'5%')):
    print(f"{t:>11}{e:>8}{(C>=t).mean():>10.1%}{(CH>=t).mean():>9.1%}{(A>=t).mean():>12.1%}{(S>=t).mean():>10.1%}")
print(f"\nmedian multiplier over complete genomes:")
print(f"   + chromosome-level : {np.median(CH/np.maximum(C,1)):.2f}x")
print(f"   any assembly level : {np.median(A/np.maximum(C,1)):.2f}x")
print(f"   16S deposits       : {np.median(S/np.maximum(C,1)):.2f}x")
