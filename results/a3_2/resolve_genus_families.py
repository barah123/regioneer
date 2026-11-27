"""A3.2 step 3c - resolve every genus name to a family, examining all candidates.

Supersedes `fetch_genus_families.py` and `repair_genus_families.py`, both of which took the first
taxid a search returned. Three separate ways that was wrong, each found by checking the output
rather than by reasoning about it:

  1. Cross-kingdom homonyms. `Bacillus` returned a stick insect (55087) ahead of the bacterium
     (1386); `Rothia` an insect ahead of the oral actinobacterium (32207); `Kingella` a plant.
     11 names in all.
  2. Within-bacteria homonyms. Constraining to `Bacteria[Subtree]` fixed (1) but `Rhodococcus`
     then returned a cyanobacterium (102231, Chroococcidiopsidaceae) ahead of the
     actinobacterium. A subtree filter is not enough; the candidates have to be inspected.
  3. The Datasets name endpoint answers for non-bacteria. With no bacterial search hit,
     `Sphaerophorus` came back as a lichen-forming fungus and `Spironema` as a protist, and both
     carried a eukaryotic family into the table.

This script fetches EVERY candidate, keeps only prokaryotic ones, and assigns a family only when
exactly one candidate has genus rank. More than one, and the record says so instead of choosing -
picking among genus-rank homonyms is not an agent decision.

A name with no prokaryotic genus record gets no family, and the family bound therefore excludes
it. That is the intended outcome for the wastebasket genera (Bacterium, Pseudobacterium, Zuberella
and the rest) and it is recorded as a measured result, not assumed.

Every family here is NCBI taxonomy as retrieved on the date in each record - D44's declared
reference version, the same source and the same endpoint as the species rows.

One JSON per genus, rewritten in place; the pre-existing values are kept under `superseded`.
"""
import glob, json, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fetch_taxonomy import esearch, efetch, parse_record, datasets_resolve, PAUSE, RETRIEVED

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "genus_cache")

# NCBI's own division labels for prokaryotes. Anything else is a homonym in another kingdom.
PROK = {"Bacteria", "Archaea", "Environmental samples"}
RANKS = ("family", "order", "class", "phylum")


def describe(taxid):
    """taxid -> flat description, or None."""
    root = efetch(taxid)
    time.sleep(PAUSE)
    r = parse_record(root) if root is not None else None
    if not r:
        return None
    d = {"taxid": r["taxid"], "scientific_name": r["scientific_name"], "rank": r["rank"],
         "division": r["division"]}
    for t in r.get("lineage_ranked", []):
        if t.get("rank") in RANKS:
            d[t["rank"]] = t.get("name")
    return d


def candidates(g):
    """All prokaryotic candidates for a genus name, plus how they were found."""
    out, route = [], "esearch_subtree_constrained"
    ids, _ = esearch("%s AND (Bacteria[Subtree] OR Archaea[Subtree])" % g)
    time.sleep(PAUSE)
    for tid in (ids or [])[:10]:
        d = describe(tid)
        if d:
            out.append(d)
    if not out:
        # not in the search index: either a retired name or no NCBI record at all. The Datasets
        # name endpoint does carry retired names, but it also answers for eukaryotes, so its
        # answer is filtered by division like any other candidate.
        route = "datasets_v2_taxonomy_name"
        tid, _ = datasets_resolve(g)
        time.sleep(PAUSE)
        if tid:
            d = describe(tid)
            if d:
                out.append(d)
    rejected = [d for d in out if d["division"] not in PROK]
    return [d for d in out if d["division"] in PROK], rejected, route


def main():
    files = sorted(glob.glob(os.path.join(CACHE, "genus_*.json")))
    print("%d genus names" % len(files), flush=True)
    amb, unres, nongenus, done = [], [], [], 0

    for i, f in enumerate(files, 1):
        rec = json.load(open(f))
        if rec.get("resolution_pass") == "all_candidates":
            done += 1
            continue
        g = rec["genus"]
        prok, rejected, route = candidates(g)
        genera = [d for d in prok if d["rank"] == "genus"]

        new = {"genus": g, "retrieved": RETRIEVED, "resolution_pass": "all_candidates",
               "resolver": route, "n_prokaryotic_candidates": len(prok),
               "candidates": prok, "rejected_non_prokaryotic": rejected,
               "taxid": None, "rank": None, "scientific_name": None,
               "family": None, "order": None, "phylum": None,
               "ambiguous": False, "note": "",
               "superseded": {k: rec.get(k) for k in
                              ("taxid", "rank", "family", "phylum", "resolver", "note")}}

        if len(genera) == 1:
            d = genera[0]
            new.update({"taxid": d["taxid"], "rank": d["rank"],
                        "scientific_name": d["scientific_name"],
                        "family": d.get("family"), "order": d.get("order"),
                        "phylum": d.get("phylum")})
            if d["scientific_name"] != g:
                # the name is a synonym NCBI maps onto a current genus node; that node's family
                # is the family of the lineage the name belonged to
                new["note"] = "name maps to current genus %s" % d["scientific_name"]
            if not d.get("family"):
                new["note"] = (new["note"] + "; " if new["note"] else "") + \
                    "genus record has no family in its lineage"
                nongenus.append(g)
        elif len(genera) > 1:
            new["ambiguous"] = True
            fams = {d.get("family") for d in genera}
            new["note"] = "%d prokaryotic genus records under this name: %s" % (
                len(genera), ", ".join("%s(%s/%s)" % (d["taxid"], d["scientific_name"],
                                                      d.get("family") or "-") for d in genera))
            if len(fams) == 1 and None not in fams:
                # homonyms disagree on taxid but not on family, so the bound is unaffected
                new["family"] = fams.pop()
                new["note"] += " - all in one family, so the family bound is unaffected"
            amb.append(g)
        elif prok:
            d = prok[0]
            new.update({"taxid": d["taxid"], "rank": d["rank"],
                        "scientific_name": d["scientific_name"]})
            new["note"] = "resolved to rank %s, not genus - no genus standing" % d["rank"]
            nongenus.append(g)
        else:
            new["note"] = ("no prokaryotic record under this name"
                           + ("; %d non-prokaryotic candidate(s) rejected" % len(rejected)
                              if rejected else ""))
            unres.append(g)

        with open(f, "w") as fh:
            json.dump(new, fh, indent=1, sort_keys=True)
        if i % 25 == 0 or i == len(files):
            print("  %d/%d" % (i, len(files)), flush=True)

    print("\n%d already done this pass" % done)
    print("ambiguous (more than one prokaryotic genus record): %d%s"
          % (len(amb), (" - " + ", ".join(amb)) if amb else ""))
    print("no genus standing (resolved to a higher rank): %d%s"
          % (len(nongenus), (" - " + ", ".join(nongenus)) if nongenus else ""))
    print("no prokaryotic record at all: %d%s"
          % (len(unres), (" - " + ", ".join(unres)) if unres else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
