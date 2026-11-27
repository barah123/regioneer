import json, os, time, urllib.parse, subprocess
from collections import defaultdict
B="/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/"
raw=B+"phase4_locked_test/raw_species_test"
by_sp=defaultdict(set)
for f in os.listdir(raw):
    if f.endswith(".json"):
        for r in json.load(open(os.path.join(raw,f))):
            by_sp[r["species_query"]].add(r["isolate_group"])
species=sorted(by_sp)
print(f"{len(species)} species to query", flush=True)
E="https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi"
out={}
for i,s in enumerate(species,1):
    term=f'"{s}"[Organism] AND "Complete Genome"[Assembly Level] AND "latest refseq"[filter]'
    url=f"{E}?db=assembly&term={urllib.parse.quote(term)}&retmax=0&retmode=json"
    n=None
    for attempt in range(3):
        try:
            r=subprocess.run(["curl","-sL","--max-time","25",url],capture_output=True,text=True)
            n=int(json.loads(r.stdout)["esearchresult"]["count"]); break
        except Exception:
            time.sleep(1.5)
    out[s]={"complete_genomes": n, "isolate_groups_16S": len(by_sp[s])}
    if i%15==0: print(f"  {i}/{len(species)}", flush=True)
    time.sleep(0.4)
json.dump(out, open("/tmp/genome_counts.json","w"), indent=2)
ok=[v for v in out.values() if v["complete_genomes"] is not None]
print(f"\nqueried OK: {len(ok)}/{len(out)}")
