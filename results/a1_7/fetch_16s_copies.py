"""A1.7 step 1 - fetch 16S copy sets from complete RefSeq genomes.

D20 records that A1.7 is new data collection, not a re-analysis: the error curve was fitted
where each organism contributed one 16S sequence, and the complete-genome tier gives each
organism its full copy set. Nothing supporting that exists on disk, so this collects it.

Route: for each species, esearch the assembly database for complete RefSeq genomes, esummary
to get the FTP path, then fetch that assembly's *_rna_from_genomic.fna.gz and keep the records
annotated as 16S ribosomal RNA. That file is small; whole genomes are not downloaded.

Writes results/a1_7/copies_<species>.json, one file per species, so an interrupted run resumes
instead of restarting. Species list comes from results/genome_counts_by_species.csv (A1.0).
"""
import csv, gzip, io, json, os, subprocess, sys, time, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
E = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils"
SPECIES_CSV = os.path.join(HERE, "..", "genome_counts_by_species.csv")
MAX_PER_SPECIES = int(os.environ.get("A1_7_MAX", "40"))


def curl(url, binary=False, tries=3, timeout="60"):
    for _ in range(tries):
        r = subprocess.run(["curl", "-sL", "--max-time", timeout, url],
                           capture_output=True)
        if r.returncode == 0 and r.stdout:
            return r.stdout if binary else r.stdout.decode("utf-8", "replace")
        time.sleep(2)
    return None


def assemblies(species):
    term = '"%s"[Organism] AND "Complete Genome"[Assembly Level] AND "latest refseq"[filter]' % species
    u = "%s/esearch.fcgi?db=assembly&term=%s&retmax=%d&retmode=json" % (
        E, urllib.parse.quote(term), MAX_PER_SPECIES)
    js = curl(u)
    if not js:
        return None
    try:
        ids = json.loads(js)["esearchresult"]["idlist"]
    except Exception:
        return None
    if not ids:
        return []
    u2 = "%s/esummary.fcgi?db=assembly&id=%s&retmode=json" % (E, ",".join(ids))
    js2 = curl(u2)
    if not js2:
        return None
    try:
        d = json.loads(js2)["result"]
    except Exception:
        return None
    out = []
    for i in ids:
        r = d.get(i, {})
        ftp = r.get("ftppath_refseq") or ""
        if ftp:
            out.append({"uid": i, "accession": r.get("assemblyaccession"),
                        "name": r.get("assemblyname"), "biosample": r.get("biosampleaccn"),
                        "ftp": ftp})
    return out


def copies_from_assembly(a):
    base = a["ftp"].rstrip("/")
    stem = base.rsplit("/", 1)[-1]
    url = "%s/%s_rna_from_genomic.fna.gz" % (base.replace("ftp://", "https://"), stem)
    raw = curl(url, binary=True)
    if not raw:
        return None
    try:
        txt = gzip.decompress(raw).decode("utf-8", "replace")
    except Exception:
        return None
    out, hdr, seq = [], None, []
    def flush():
        if hdr is not None and "16S ribosomal RNA" in hdr:
            s = "".join(seq).upper()
            out.append({"header": hdr, "seq": s, "len": len(s)})
    for line in txt.splitlines():
        if line.startswith(">"):
            flush(); hdr, seq = line[1:], []
        elif hdr is not None:
            seq.append(line.strip())
    flush()
    return out


def main(species_list):
    for n, sp in enumerate(species_list, 1):
        path = os.path.join(HERE, "copies_%s.json" % sp.replace(" ", "_").replace("/", "_"))
        if os.path.exists(path):
            continue
        asms = assemblies(sp)
        rec = {"species": sp, "query_date": time.strftime("%Y-%m-%d"),
               "max_per_species": MAX_PER_SPECIES, "assemblies": []}
        if asms is None:
            rec["error"] = "assembly query failed"
        else:
            for a in asms:
                cps = copies_from_assembly(a)
                a2 = dict(a)
                if cps is None:
                    a2["error"] = "rna_from_genomic fetch failed"
                    a2["copies"] = []
                else:
                    a2["copies"] = cps
                rec["assemblies"].append(a2)
                time.sleep(0.4)
        json.dump(rec, open(path, "w"))
        nc = sum(len(a.get("copies", [])) for a in rec["assemblies"])
        print("%4d/%d  %-45s assemblies=%-3d copies=%d" % (
            n, len(species_list), sp[:45], len(rec["assemblies"]), nc), flush=True)
        time.sleep(0.4)


if __name__ == "__main__":
    allsp = [r["species"] for r in csv.DictReader(open(SPECIES_CSV))]
    if len(sys.argv) > 1 and sys.argv[1] == "--probe":
        main(allsp[:2])
    else:
        main(allsp)
