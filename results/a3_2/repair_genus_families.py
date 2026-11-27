"""A3.2 step 3b - repair genus records that resolved to a non-bacterial homonym.

`fetch_genus_families.py` took the first taxid `esearch` returned. For 11 genus names that was an
animal, plant, fungus or protist, because NCBI carries homonyms across kingdoms and ranks them
ahead of the bacterium:

    Bacillus     -> 55087   a stick insect (Arthropoda / Bacillidae)
    Rothia       -> 1380124 an insect (Arthropoda), not the oral actinobacterium (32207)
    Kingella     -> 52002   a plant (Streptophyta), not the oral betaproteobacterium (32257)
    Centipeda, Leptothrix, Paracoccus, Rhodococcus, Ristella, Sphaerophorus, Spironema likewise.

That is not a cosmetic error. The family bound compares the prior genus's family to the current
genus's family, so a homonym's family silently EXCLUDES a prior genus that the bound should
retain. Rothia, Kingella and Centipeda are all real oral genera, so this could have changed the
measured panel counts rather than only the recorded reason.

The fix: re-resolve under `AND (Bacteria[Subtree] OR Archaea[Subtree])`, which returns exactly one
hit for each of these. Still D44's declared source, still the same endpoint, one extra filter.
`division` is now stored on every record so a homonym cannot pass unnoticed again.

Also re-probes the 27 names that returned nothing, under the same constraint, so that "no standing
family" is a measured outcome rather than a failed query.
"""
import glob, json, os, re, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fetch_taxonomy import esearch, efetch, parse_record, datasets_resolve, PAUSE, RETRIEVED

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "genus_cache")

# Phyla that appear in this set under Bacteria or Archaea. Used only to decide which cached
# records need re-probing; the repaired records are constrained by NCBI's own subtree filter,
# not by this list.
PROK_DIVISIONS = {"Bacteria", "Archaea", "Environmental samples", "Unclassified"}


def resolve_prokaryote(g):
    """(taxid, resolver) for a genus name, constrained to Bacteria or Archaea."""
    term = "%s AND (Bacteria[Subtree] OR Archaea[Subtree])" % g
    ids, _ = esearch(term)
    time.sleep(PAUSE)
    if ids:
        return ids[0], "esearch_subtree_constrained"
    # retired genus names are not in the search index at all; the Datasets name endpoint does
    # carry some of them, and the division check below catches anything it returns wrongly
    tid, _ = datasets_resolve(g)
    time.sleep(PAUSE)
    return (tid, "datasets_v2_taxonomy_name") if tid else (None, None)


def fill(rec, taxid, resolver):
    root = efetch(taxid)
    time.sleep(PAUSE)
    r = parse_record(root) if root is not None else None
    if not r:
        rec["note"] = "efetch failed for taxid %s" % taxid
        return rec
    rec.update({"taxid": r["taxid"], "rank": r["rank"], "division": r["division"],
                "scientific_name": r["scientific_name"], "resolver": resolver,
                "family": None, "order": None, "phylum": None, "note": ""})
    for t in r.get("lineage_ranked", []):
        if t.get("rank") in ("family", "order", "phylum"):
            rec[t["rank"]] = t.get("name")
    if r["rank"] != "genus":
        rec["note"] = "resolved to rank %s, not genus" % r["rank"]
    if r["division"] not in PROK_DIVISIONS:
        # should not happen under the subtree filter; recorded rather than trusted
        rec["note"] = ((rec["note"] + "; ") if rec["note"] else "") + \
            "division %s is not prokaryotic" % r["division"]
    return rec


def main():
    repaired, still_unresolved, unchanged = [], [], 0
    for f in sorted(glob.glob(os.path.join(CACHE, "genus_*.json"))):
        rec = json.load(open(f))
        g = rec["genus"]

        # a record already carrying a division is one this script has seen; skip the rest only
        # if it is prokaryotic and resolved
        needs = (rec.get("taxid") is None) or (rec.get("division") not in PROK_DIVISIONS)
        if not needs:
            unchanged += 1
            continue

        before = (rec.get("taxid"), rec.get("family"), rec.get("phylum"))
        taxid, resolver = resolve_prokaryote(g)
        if taxid:
            rec = fill(rec, taxid, resolver)
            rec["repaired_from"] = {"taxid": before[0], "family": before[1], "phylum": before[2]}
            repaired.append((g, before, rec["taxid"], rec["family"], rec["phylum"], rec["note"]))
        else:
            rec["division"] = None
            rec["note"] = ("no Bacteria or Archaea record under this name "
                           "(searched constrained and unconstrained)")
            rec["taxid"] = rec["family"] = rec["phylum"] = rec["order"] = None
            rec["rank"] = None
            rec["repaired_from"] = {"taxid": before[0], "family": before[1], "phylum": before[2]}
            still_unresolved.append(g)

        rec["repaired"] = RETRIEVED
        with open(f, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)

    print("%d records already prokaryotic and resolved" % unchanged)
    print("\n-- REPAIRED (%d) --" % len(repaired))
    for g, b, t, fam, ph, note in repaired:
        print("   %-20s was taxid %-9s %-20s -> now %-9s %-24s %-18s %s"
              % (g, b[0] or "none", b[2] or "-", t, fam or "no family", ph or "-", note))
    print("\n-- NO PROKARYOTIC RECORD UNDER THIS NAME (%d) --" % len(still_unresolved))
    print("   " + ", ".join(still_unresolved))
    return 0


if __name__ == "__main__":
    sys.exit(main())
