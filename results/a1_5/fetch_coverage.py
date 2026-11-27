"""A1.5 - reference coverage on the declared habitat frames.

Frame: the species in the Stage 4 habitat panels (D34, D35), which were NOT screened for
reference depth. This is the unselected frame the 86.2% figure lacked.

Three tiers are counted, never merged (the contract forbids merging):
  A          complete RefSeq genomes
  A+B_cur    complete genomes + curated full-length 16S (NCBI RefSeq targeted loci, biomol_rrna)
  A+B_dep    complete genomes + all GenBank 16S deposits 1,200-1,600 nt

The plan names "SILVA or equivalent curated full-length 16S references". SILVA itself needs a
multi-gigabyte bulk download and was not used; both NCBI equivalents are reported separately
rather than one being chosen as "the" equivalent, since substituting a method is not the
agent's decision. The deviation is recorded in the output.

One JSON per species so an interrupted run resumes.
"""
import csv, glob, json, os, subprocess, time, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
E = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi"


def count(db, term):
    url = "%s?db=%s&term=%s&retmax=0&retmode=json" % (E, db, urllib.parse.quote(term))
    for _ in range(3):
        r = subprocess.run(["curl", "-sL", "--max-time", "25", url],
                           capture_output=True, text=True)
        try:
            return int(json.loads(r.stdout)["esearchresult"]["count"])
        except Exception:
            time.sleep(1.5)
    return None


species = {}
for f in sorted(glob.glob(os.path.join(HERE, "..", "..", "habitat_panels", "*.tsv"))):
    for r in csv.DictReader(open(f), delimiter="\t"):
        species.setdefault(r["species"], []).append((r["habitat"], float(r["prevalence"])))

sp_list = sorted(species)
print("%d unique species across %d habitat files" % (len(sp_list), len(glob.glob(
    os.path.join(HERE, "..", "..", "habitat_panels", "*.tsv")))), flush=True)

for i, sp in enumerate(sp_list, 1):
    path = os.path.join(HERE, "cov_%s.json" % sp.replace(" ", "_").replace("/", "_"))
    if os.path.exists(path):
        continue
    org = '"%s"[Organism]' % sp
    rec = {
        "species": sp,
        "habitats": species[sp],
        "complete_genomes": count("assembly", org + ' AND "Complete Genome"[Assembly Level] AND "latest refseq"[filter]'),
        "curated_16S": count("nuccore", org + ' AND biomol_rrna[PROP] AND refseq[filter] AND 1200:1600[SLEN]'),
        "deposit_16S": count("nuccore", org + ' AND "16S ribosomal RNA"[Title] AND 1200:1600[SLEN]'),
        "query_date": time.strftime("%Y-%m-%d"),
    }
    json.dump(rec, open(path, "w"))
    if i % 25 == 0:
        print("  %d/%d" % (i, len(sp_list)), flush=True)
    time.sleep(0.34)
print("done", flush=True)
