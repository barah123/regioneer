import json, time, urllib.parse, subprocess
d=json.load(open("/tmp/genome_counts.json"))
species=sorted(d)
E="https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi"
def count(term):
    url=f"{E}?db=assembly&term={urllib.parse.quote(term)}&retmax=0&retmode=json"
    for _ in range(3):
        try:
            r=subprocess.run(["curl","-sL","--max-time","25",url],capture_output=True,text=True)
            return int(json.loads(r.stdout)["esearchresult"]["count"])
        except Exception: time.sleep(1.5)
    return None
out={}
for i,s in enumerate(species,1):
    base=f'"{s}"[Organism] AND "latest refseq"[filter]'
    out[s]={"complete": d[s]["complete_genomes"],
            "any_level": count(base),
            "chromosome_or_better": count(base+' AND ("Complete Genome"[Assembly Level] OR "Chromosome"[Assembly Level])'),
            "deposits_16S": d[s]["isolate_groups_16S"]}
    if i%20==0: print(f"  {i}/{len(species)}", flush=True)
    time.sleep(0.5)
json.dump(out, open("/tmp/asm_levels.json","w"), indent=2)
print("DONE")
