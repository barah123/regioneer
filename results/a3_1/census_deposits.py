"""Count-only census of nuccore 16S deposit records per panel species, before any extraction.

Mirrors results/a3_1/census_assemblies.py exactly: count first, decide a cap only with real
numbers in hand, extract only after. Query verified against results/a1_5/fetch_coverage.py,
the script that already produced the per-species counts behind coverage_by_frame.csv and,
through it, D43's "deposits" column - not reconstructed from memory.

Two counts per species, both from nuccore:
  - deposit_16S_any_length: txid<N>[Organism:exp] AND "16S ribosomal RNA"[Title]
  - deposit_16S_1200_1600:  the same, AND 1200:1600[SLEN] - the EXACT filter already decided
    and already baked into D43's numbers. Reconciling this count against coverage_by_frame.csv
    where species overlap is the same check A3.1 ran against the assembly census.
"""
import csv, json, os, subprocess, sys, time, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
CACHE = os.path.join(HERE, "census_deposits")
E = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi"
PAUSE = 0.36
RETRIEVED = time.strftime("%Y-%m-%d")


def count(term):
    # curl treats unescaped [ and ] as its own glob-range syntax, and this term contains both
    # ([Organism:exp], [Title], [SLEN]). Manually replacing only spaces and quotes - what the
    # first version of this script did - left those unencoded and every request failed. Fixed
    # by using urllib.parse.quote for the whole term, exactly as the project's own working
    # precedent (results/a1_0_scripts/genomes.py) already does, plus --globoff as a second,
    # independent guard against the same curl behaviour.
    url = "%s?db=nuccore&term=%s&retmax=0&retmode=json" % (E, urllib.parse.quote(term))
    for attempt in range(4):
        r = subprocess.run(["curl", "-sL", "--globoff", "--max-time", "40", url],
                           capture_output=True, text=True)
        if r.returncode == 0 and r.stdout.strip():
            try:
                d = json.loads(r.stdout)
            except Exception:
                time.sleep(1.5 * (attempt + 1)); continue
            if "esearchresult" in d and "count" in d["esearchresult"]:
                return int(d["esearchresult"]["count"]), ""
            return None, "no esearchresult.count: %s" % json.dumps(d)[:200]
        time.sleep(1.5 * (attempt + 1))
    return None, "request failed after 4 attempts"


def main():
    os.makedirs(CACHE, exist_ok=True)
    rows = [r for r in csv.DictReader(open(CROSSWALK), delimiter="\t") if r["ncbi_taxid"]]
    seen, todo = set(), []
    for r in sorted(rows, key=lambda x: x["label"]):
        if r["ncbi_taxid"] in seen:
            continue
        seen.add(r["ncbi_taxid"])
        todo.append(r)
    print("%d distinct taxids" % len(todo), flush=True)

    for i, r in enumerate(todo, 1):
        taxid = r["ncbi_taxid"]
        jp = os.path.join(CACHE, "census_%s.json" % taxid)
        if os.path.exists(jp):
            continue
        base = 'txid%s[Organism:exp] AND "16S ribosomal RNA"[Title]' % taxid
        n_any, e1 = count(base); time.sleep(PAUSE)
        n_120060, e2 = count(base + " AND 1200:1600[SLEN]"); time.sleep(PAUSE)
        rec = {"taxid": taxid, "ncbi_name": r["ncbi_name"], "label": r["label"],
               "habitats": r["habitats"], "retrieved": RETRIEVED,
               "deposit_16S_any_length": n_any, "deposit_16S_1200_1600": n_120060,
               "error_any": e1, "error_1200_1600": e2}
        with open(jp, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)
        if i % 25 == 0 or i == len(todo):
            print("  %d/%d  %-28s any=%s  1200-1600=%s" % (
                i, len(todo), r["ncbi_name"][:28], n_any, n_120060), flush=True)
    print("done", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
