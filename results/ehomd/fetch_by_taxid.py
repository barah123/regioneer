"""Oral rebuild step 2 - recount references using eHOMD's NCBI taxid instead of the name.

The A1.5 counts queried NCBI by species name. 23 oral species returned zero, 22 of them
carrying HMT or strain-code names a name query cannot resolve. eHOMD supplies an NCBI taxid
for each taxon, so the same counts are taken by taxid, which does not depend on the name
string matching.
"""
import csv, json, os, subprocess, time, urllib.parse
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
E = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi"

def count(db, term):
    url = "%s?db=%s&term=%s&retmax=0&retmode=json" % (E, db, urllib.parse.quote(term))
    for _ in range(3):
        r = subprocess.run(["curl", "-sL", "--max-time", "25", url], capture_output=True, text=True)
        try: return int(json.loads(r.stdout)["esearchresult"]["count"])
        except Exception: time.sleep(1.5)
    return None

rows = list(csv.DictReader(open(os.path.join(ROOT, "results", "oral_ehomd_mapping.csv"))))
rows = [r for r in rows if r["ncbi_taxid"] and r["ncbi_taxid"] != "0"]
print("querying %d oral taxa by NCBI taxid" % len(rows), flush=True)
out = []
for i, r in enumerate(rows, 1):
    p = os.path.join(HERE, "taxid_%s.json" % r["ncbi_taxid"])
    if os.path.exists(p):
        out.append(json.load(open(p))); continue
    t = "txid%s[Organism:exp]" % r["ncbi_taxid"]
    rec = dict(r)
    rec["complete_genomes_taxid"] = count("assembly", t + ' AND "Complete Genome"[Assembly Level] AND "latest refseq"[filter]')
    rec["deposit_16S_taxid"] = count("nuccore", t + ' AND "16S ribosomal RNA"[Title] AND 1200:1600[SLEN]')
    rec["query_date"] = time.strftime("%Y-%m-%d")
    json.dump(rec, open(p, "w")); out.append(rec)
    if i % 25 == 0: print("  %d/%d" % (i, len(rows)), flush=True)
    time.sleep(0.34)
with open(os.path.join(ROOT, "results", "oral_rebuild_counts.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
print("wrote results/oral_rebuild_counts.csv (%d rows)" % len(out), flush=True)
