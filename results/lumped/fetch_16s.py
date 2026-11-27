"""Fetch 16S sequences for L. jensenii and L. mulieris to test whether the lumped unit
carries more haplotype diversity than its larger member."""
import json, os, subprocess, time, urllib.parse
HERE=os.path.dirname(os.path.abspath(__file__))
E="https://eutils.ncbi.nlm.nih.gov/entrez/eutils"
def get(sp):
    t='"%s"[Organism] AND "16S ribosomal RNA"[Title] AND 1200:1600[SLEN]'%sp
    u="%s/esearch.fcgi?db=nuccore&term=%s&retmax=500&retmode=json"%(E,urllib.parse.quote(t))
    ids=json.loads(subprocess.run(["curl","-sL","--max-time","40",u],capture_output=True,text=True).stdout)["esearchresult"]["idlist"]
    if not ids: return []
    seqs=[]
    for i in range(0,len(ids),100):
        u2="%s/efetch.fcgi?db=nuccore&id=%s&rettype=fasta&retmode=text"%(E,",".join(ids[i:i+100]))
        txt=subprocess.run(["curl","-sL","--max-time","90",u2],capture_output=True,text=True).stdout
        cur=None
        for line in txt.splitlines():
            if line.startswith(">"):
                if cur: seqs.append("".join(cur[1]))
                cur=(line,[])
            elif cur: cur[1].append(line.strip())
        if cur: seqs.append("".join(cur[1]))
        time.sleep(0.5)
    return [s.upper() for s in seqs if s]
out={}
for sp in ("Lactobacillus jensenii","Lactobacillus mulieris"):
    out[sp]=get(sp); print("%-28s %d sequences"%(sp,len(out[sp])),flush=True)
json.dump(out,open(os.path.join(HERE,"seqs.json"),"w"))
print("done",flush=True)
