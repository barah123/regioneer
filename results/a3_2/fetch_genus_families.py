"""A3.2 step 3 - family placement for every genus the crosswalk names.

The family bound (project lead, 24 Nov 2026, resolving Q18): a prior genus counts toward D46's
union only when the prior and current genus sit in the SAME FAMILY under the declared taxonomy.
Applying it needs a family for every prior genus, not just for the species.

The family is taken from the genus record's own lineage under D44's declared NCBI version, the
same way `ncbi_family` is taken for species. A prior genus with no standing genus record has no
family, and the bound excludes it - that outcome is recorded, not assumed.

Reuses the two-stage resolver from `fetch_taxonomy.py`: esearch first, then the Datasets v2 name
endpoint for names the search index no longer carries. Retired GENUS names have the same
indexing problem retired species names do.

One JSON per genus so an interrupted run resumes.
"""
import csv, glob, json, os, re, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fetch_taxonomy import esearch, efetch, datasets_resolve, parse_record, PAUSE, RETRIEVED

HERE = os.path.dirname(os.path.abspath(__file__))
CROSSWALK = os.path.join(HERE, "..", "taxonomy_crosswalk.tsv")
CACHE = os.path.join(HERE, "genus_cache")

PRIOR_COLS = ("prior_genus_synonym", "prior_genus_name", "prior_genus_includes")


def wanted_genera():
    """Every genus name the crosswalk mentions: current, prior, and eHOMD."""
    names = set()
    for r in csv.DictReader(open(CROSSWALK), delimiter="\t"):
        if r["ncbi_genus"]:
            names.add(r["ncbi_genus"])
        if r["label_genus"]:
            names.add(r["label_genus"])
        if r["ehomd_genus"]:
            names.add(r["ehomd_genus"])
        for c in PRIOR_COLS:
            for g in r[c].split(";"):
                if g:
                    names.add(g)
    # eHOMD writes unnamed genus groups as "Family [G1]"; the family is the literal first token
    # and there is nothing to resolve, so they are handled by the caller, not fetched.
    return sorted(n for n in names if n and "[" not in n)


def main():
    os.makedirs(CACHE, exist_ok=True)
    names = wanted_genera()
    print("%d distinct genus names to place" % len(names), flush=True)

    for i, g in enumerate(names, 1):
        slug = re.sub(r"[^A-Za-z0-9]+", "_", g).strip("_")
        path = os.path.join(CACHE, "genus_%s.json" % slug)
        if os.path.exists(path):
            continue

        rec = {"genus": g, "retrieved": RETRIEVED, "resolver": "esearch",
               "taxid": None, "rank": None, "family": None, "order": None,
               "phylum": None, "scientific_name": None, "note": ""}

        ids, _ = esearch(g)
        time.sleep(PAUSE)
        if not ids:
            tid, why = datasets_resolve(g)
            time.sleep(PAUSE)
            if tid:
                ids, rec["resolver"] = [tid], "datasets_v2_taxonomy_name"
            else:
                rec["note"] = "unresolved: %s" % why

        if ids:
            root = efetch(ids[0])
            time.sleep(PAUSE)
            r = parse_record(root) if root is not None else None
            if r:
                rec["taxid"] = r["taxid"]
                rec["rank"] = r["rank"]
                rec["scientific_name"] = r["scientific_name"]
                for t in r.get("lineage_ranked", []):
                    if t.get("rank") == "family":
                        rec["family"] = t.get("name")
                    elif t.get("rank") == "order":
                        rec["order"] = t.get("name")
                    elif t.get("rank") == "phylum":
                        rec["phylum"] = t.get("name")
                # a name that resolves to something that is not a genus has no genus standing
                if r["rank"] != "genus":
                    rec["note"] = "resolved to rank %s, not genus" % r["rank"]
            else:
                rec["note"] = "efetch failed for taxid %s" % ids[0]

        with open(path, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)

        if i % 25 == 0 or i == len(names):
            print("  %d/%d" % (i, len(names)), flush=True)

    print("done", flush=True)


if __name__ == "__main__":
    sys.exit(main())
