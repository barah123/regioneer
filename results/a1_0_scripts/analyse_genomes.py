import json, numpy as np
d=json.load(open("/tmp/genome_counts.json"))
ok={k:v for k,v in d.items() if v["complete_genomes"] is not None}
g=np.array([v["complete_genomes"] for v in ok.values()])
s=np.array([v["isolate_groups_16S"] for v in ok.values()])
print(f"species queried successfully: {len(ok)} / {len(d)}")
print()
print("COMPLETE REFSEQ GENOMES PER SPECIES")
print(f"  median {np.median(g):.0f}   quartiles {np.percentile(g,25):.0f} / {np.median(g):.0f} / {np.percentile(g,75):.0f}")
print(f"  min {g.min()}   max {g.max()}   zero genomes: {(g==0).sum()} species")
print()
print("16S DEPOSITS (the optimistic count I reported before)")
print(f"  median {np.median(s):.0f}   quartiles {np.percentile(s,25):.0f} / {np.median(s):.0f} / {np.percentile(s,75):.0f}")
print()
print(f"{'threshold':>11}{'error rate':>12}{'complete genomes':>20}{'16S deposits':>16}")
for t,e in ((2,'20%'),(5,'15%'),(12,'10%'),(20,'~8%'),(63,'5%')):
    print(f"{t:>11}{e:>12}{(g>=t).mean():>19.1%}{(s>=t).mean():>16.1%}")
print()
rat=[v["complete_genomes"]/v["isolate_groups_16S"] for v in ok.values() if v["isolate_groups_16S"]>0]
print(f"ratio complete genomes / 16S deposits: median {np.median(rat):.2f}")
print()
worst=sorted(ok.items(), key=lambda x:x[1]["complete_genomes"])[:12]
print("THINNEST SPECIES (complete genomes / 16S deposits):")
for k,v in worst: print(f"   {k[:42]:44}{v['complete_genomes']:>5}{v['isolate_groups_16S']:>7}")
