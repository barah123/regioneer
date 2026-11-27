"""A3.1 step 1 - how many genome assemblies exist for each panel species.

Implementation plan Stage 3.1 asks for a manifest per protocol section 6.2, with every genome
carrying accession and version, BioSample link, assembly level, source, retrieval date, taxon,
taxonomy version, quality flags, checksum and inclusion reason. Before any of that can be
fetched, two things have to be known rather than assumed:

  * how many assemblies exist per species, so the size of the manifest is a measurement;
  * whether any species is large enough that a per-species cap would be needed - which is a
    sample-size decision and therefore not an agent decision.

This script answers only that. It downloads no assemblies and writes no manifest. It records,
for each panel species, the RefSeq assembly count at complete-genome level, at
complete-or-chromosome level, and at any level.

Keyed on **taxid**, not on name, as the project lead directed: taxids come from
`results/taxonomy_crosswalk.tsv`, which resolved them against D44's declared NCBI version. Name
queries would reintroduce the retired-name problem A3.2 measured.

Source: NCBI Datasets v2 genome dataset_report, `total_count` only. Same declared reference
source as the crosswalk, reached by the endpoint that reports counts.

One JSON per species so an interrupted run resumes.
"""
import csv, glob, json, os, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
CACHE = os.path.join(HERE, "census")
API = "https://api.ncbi.nlm.nih.gov/datasets/v2alpha/genome/taxon"
PAUSE = 0.35
RETRIEVED = time.strftime("%Y-%m-%d")

# Counted separately rather than summed, because "complete or chromosome" is the tier boundary
# D43 draws for copy-aware analysis and "any level" is the ceiling on what could ever be used.
#
# Each level is a LIST of filter values, repeated as separate query parameters. A comma-joined
# list is rejected by the endpoint with HTTP 400 - see the defect note at the foot of this file.
LEVELS = {
    "complete": ["complete_genome"],
    "complete_or_chromosome": ["complete_genome", "chromosome"],
    "any_level": [],
}


def count(taxid, levels):
    url = "%s/%s/dataset_report?filters.assembly_source=refseq&page_size=1" % (API, taxid)
    for lvl in levels:
        url += "&filters.assembly_level=%s" % lvl
    for attempt in range(4):
        r = subprocess.run(["curl", "-sL", "--max-time", "45", url],
                           capture_output=True, text=True)
        if r.returncode == 0 and r.stdout.strip():
            try:
                d = json.loads(r.stdout)
            except Exception:
                time.sleep(1.5 * (attempt + 1))
                continue
            # The endpoint signals failure two ways: a list under "errors" and a single
            # HTTP-style object under "error"/"code"/"message". Checking only the first is
            # what let a rejected filter be recorded as a count of zero.
            if d.get("errors"):
                return None, "; ".join(str(e) for e in d["errors"])
            if d.get("error") or d.get("code"):
                return None, "%s %s: %s" % (d.get("code"), d.get("error"), d.get("message"))
            if "total_count" in d:
                return int(d["total_count"]), ""
            # A genuine zero comes back as an empty object. Anything else with no total_count
            # is an unexplained answer and is recorded as such rather than coerced to zero.
            if d == {}:
                return 0, ""
            return None, "no total_count and body not empty: %s" % json.dumps(d)[:200]
        time.sleep(1.5 * (attempt + 1))
    return None, "request failed after 4 attempts"


def main():
    os.makedirs(CACHE, exist_ok=True)
    rows = [r for r in csv.DictReader(open(CROSSWALK), delimiter="\t")]
    todo = [r for r in rows if r["ncbi_taxid"]]
    print("%d of %d panel labels carry a taxid" % (len(todo), len(rows)), flush=True)

    for i, r in enumerate(sorted(todo, key=lambda x: x["label"]), 1):
        path = os.path.join(CACHE, "census_%s.json" % r["ncbi_taxid"])
        if os.path.exists(path):
            continue
        rec = {"label": r["label"], "taxid": r["ncbi_taxid"], "ncbi_name": r["ncbi_name"],
               "habitats": r["habitats"], "retrieved": RETRIEVED,
               "source": "NCBI Datasets v2 genome dataset_report, assembly_source=refseq",
               "counts": {}, "errors": {}}
        for key, lvl in LEVELS.items():
            n, err = count(r["ncbi_taxid"], lvl)
            time.sleep(PAUSE)
            rec["counts"][key] = n
            if err:
                rec["errors"][key] = err
        with open(path, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)
        if i % 25 == 0 or i == len(todo):
            print("  %d/%d" % (i, len(todo)), flush=True)

    print("done", flush=True)
    return 0


def repair(key):
    """Recount one level over every cached record, overwriting that field only."""
    paths = sorted(glob.glob(os.path.join(CACHE, "census_*.json")))
    print("repairing %r on %d records" % (key, len(paths)), flush=True)
    for i, p in enumerate(paths, 1):
        rec = json.load(open(p))
        n, err = count(rec["taxid"], LEVELS[key])
        time.sleep(PAUSE)
        rec.setdefault("superseded", {})[key] = rec["counts"].get(key)
        rec["counts"][key] = n
        rec["errors"].pop(key, None)
        if err:
            rec["errors"][key] = err
        rec["repaired"] = {key: RETRIEVED}
        with open(p, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)
        if i % 25 == 0 or i == len(paths):
            print("  %d/%d" % (i, len(paths)), flush=True)
    print("done", flush=True)
    return 0


# Defect found 24 November 2026, after the first full run.
#
# `complete_or_chromosome` came back as 0 for all 483 species. The cause was two coding errors
# compounding: the level filter was sent as "complete_genome,chromosome", which the endpoint
# rejects with HTTP 400, and the rejection was carried in a field named "error" while the code
# checked only "errors". `int(d.get("total_count") or 0)` then turned the unanswered request
# into a count of zero. A rejected query was recorded as a measurement of none.
#
# Both are fixed above. The repair path recounts only that field and keeps the wrong value
# under `superseded` rather than erasing it.
if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "repair":
        sys.exit(repair(sys.argv[2]))
    sys.exit(main())
