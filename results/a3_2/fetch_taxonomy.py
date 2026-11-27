"""A3.2 step 1 - fetch NCBI taxonomy records for every habitat panel species.

Frame: the 488 unique species in `habitat_panels/*.tsv`, which is the frame D46's union rule
has to be applied on. No prevalence cut is applied here; the cut belongs to whoever uses the
crosswalk, not to the crosswalk itself.

Declared versions (D44):
  prevalence and membership   MetaPhlAn as shipped in curatedMetagenomicData 3.20.0
  reference and panel side    NCBI taxonomy as retrieved on the date recorded in each file

Two things this script found before it was written, which is why it works the way it does:

  1. `esearch db=taxonomy` on a PRIOR name returns 0 hits. "Bacteroides vulgatus" finds
     nothing, yet taxid 821 (Phocaeicola vulgatus) carries
     `Synonym: Bacteroides vulgatus Eggerth and Gagnon 1933 (Approved Lists 1980)`.
     So prior circumscriptions - the thing D46's union rule needs - are NOT reachable by name
     search. They are only reachable by fetching the current record and reading OtherNames,
     and the authority string has to be stripped off the end.

  2. "Segatella melaninogenica" returns 0 hits as retrieved today. The genus Segatella exists
     (taxid 2974251) but melaninogenica has not been moved into it; taxid 28132 is still
     Prevotella melaninogenica. D44's own worked example does not exist in the declared source.

This script only retrieves and caches. It decides nothing. `build_crosswalk.py` turns the
cache into the crosswalk table, and flags conflicts rather than resolving them.

One JSON per species, so an interrupted run resumes.
"""
import csv, glob, json, os, re, subprocess, sys, time, urllib.parse
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
PANELS = os.path.join(HERE, "..", "..", "habitat_panels")
EUTILS = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils"
PAUSE = 0.4                      # under the 3 requests/second limit for unkeyed access
RETRIEVED = time.strftime("%Y-%m-%d")


def get(url):
    for attempt in range(4):
        r = subprocess.run(["curl", "-sL", "--max-time", "30", url],
                           capture_output=True, text=True)
        if r.returncode == 0 and r.stdout.strip():
            return r.stdout
        time.sleep(1.5 * (attempt + 1))
    return None


def esearch(term):
    """Return (list of taxids, total count). Count can exceed the list if NCBI found many."""
    url = "%s/esearch.fcgi?db=taxonomy&term=%s&retmax=20&retmode=json" % (
        EUTILS, urllib.parse.quote(term))
    txt = get(url)
    if txt is None:
        return None, None
    try:
        res = json.loads(txt)["esearchresult"]
        return res.get("idlist", []), int(res.get("count", 0))
    except Exception:
        return None, None


def datasets_resolve(name):
    """Label -> taxid for names `esearch` cannot find. Returns (taxid, reason).

    Needed because `esearch db=taxonomy` indexes only CURRENT scientific names. Taxid 165179 is
    `Segatella copri` and carries `Synonym: Prevotella copri Hayashi et al. 2007`, yet searching
    "Prevotella copri" returns 0 hits, with or without [All Names], and an epithet alone returns
    0 as well. 41 of the 488 panel labels are unreachable that way. NCBI's Datasets v2 taxonomy
    endpoint does resolve retired names, and it is the same declared source (D44) reached by a
    different official endpoint.

    This is used ONLY to obtain a taxid. Every field in the crosswalk still comes from the
    `efetch` record for that taxid, so no row mixes two retrieval routes.
    """
    url = ("https://api.ncbi.nlm.nih.gov/datasets/v2alpha/taxonomy/taxon/%s"
           % urllib.parse.quote(name))
    txt = get(url)
    if txt is None:
        return None, "datasets endpoint unreachable"
    try:
        node = (json.loads(txt).get("taxonomy_nodes") or [{}])[0]
    except Exception:
        return None, "datasets response not parseable"
    if node.get("errors"):
        return None, "; ".join(e.get("reason", "") for e in node["errors"])
    tid = (node.get("taxonomy") or {}).get("tax_id")
    return (str(tid) if tid else None), ("no tax_id in response" if not tid else "")


def efetch(taxid):
    """Full taxonomy record as parsed XML, or None."""
    url = "%s/efetch.fcgi?db=taxonomy&id=%s&retmode=xml" % (EUTILS, taxid)
    txt = get(url)
    if txt is None:
        return None
    try:
        return ET.fromstring(txt)
    except ET.ParseError:
        return None


def parse_record(root):
    """Pull out everything the crosswalk needs. No interpretation here."""
    tx = root.find("Taxon")
    if tx is None:
        return None
    out = {
        "taxid": tx.findtext("TaxId"),
        "scientific_name": tx.findtext("ScientificName"),
        "rank": tx.findtext("Rank"),
        "division": tx.findtext("Division"),
        "lineage": tx.findtext("Lineage"),
        "parent_taxid": tx.findtext("ParentTaxId"),
        "lineage_ranked": [],
        "other_names": {},
    }
    lex = tx.find("LineageEx")
    if lex is not None:
        out["lineage_ranked"] = [
            {"taxid": t.findtext("TaxId"), "name": t.findtext("ScientificName"),
             "rank": t.findtext("Rank")}
            for t in lex.findall("Taxon")
        ]
    on = tx.find("OtherNames")
    if on is not None:
        for child in on:
            # <Name> is a structured sub-element, not a plain string; keep its DispName.
            if child.tag == "Name":
                val = child.findtext("DispName")
            else:
                val = (child.text or "").strip()
            if val:
                out["other_names"].setdefault(child.tag, []).append(val)
    return out


# ---- query forms ------------------------------------------------------------------------------
# MetaPhlAn labels are not all NCBI-queryable as written. Each alternative is tried in order and
# the form that matched is recorded, so the crosswalk can say how every row was resolved. A label
# that only matches after alteration is flagged in the crosswalk, never silently accepted.

def query_forms(label):
    forms = [("exact", label)]
    seen = {label}

    def add(kind, s):
        s = re.sub(r"\s+", " ", s).strip()
        if s and s not in seen:
            seen.add(s)
            forms.append((kind, s))

    # MetaPhlAn appends _1, _2 ... to split SGBs that share a species name
    stripped = re.sub(r"_\d+$", "", label)
    if stripped != label:
        add("sgb_suffix_stripped", stripped)
    # provisional-placement brackets, e.g. [Eubacterium] rectale
    if "[" in label or "]" in label:
        add("brackets_removed", label.replace("[", "").replace("]", ""))
        add("brackets_stripped_suffix", re.sub(r"_\d+$", "", label).replace("[", "").replace("]", ""))
    return forms


def main():
    os.makedirs(os.path.join(HERE, "cache"), exist_ok=True)
    species = {}
    for f in sorted(glob.glob(os.path.join(PANELS, "*.tsv"))):
        for r in csv.DictReader(open(f), delimiter="\t"):
            species.setdefault(r["species"], []).append(
                (r["habitat"], float(r["prevalence"])))

    sp_list = sorted(species)
    print("%d unique species across %d habitat files" % (len(sp_list), len(
        glob.glob(os.path.join(PANELS, "*.tsv")))), flush=True)

    for i, sp in enumerate(sp_list, 1):
        slug = re.sub(r"[^A-Za-z0-9]+", "_", sp).strip("_")
        path = os.path.join(HERE, "cache", "tax_%s.json" % slug)
        if os.path.exists(path):
            continue

        rec = {"label": sp, "habitats": species[sp], "retrieved": RETRIEVED,
               "taxonomy_source": "NCBI taxonomy via E-utilities",
               "queries": [], "matched_form": None, "taxids": [], "hit_count": None,
               "record": None, "fetch_error": None, "resolver": "esearch"}

        for kind, term in query_forms(sp):
            ids, count = esearch(term)
            time.sleep(PAUSE)
            rec["queries"].append({"form": kind, "term": term,
                                   "count": count, "idlist": ids})
            if ids:
                rec["matched_form"] = kind
                rec["taxids"] = ids
                rec["hit_count"] = count
                break
            if ids is None:
                rec["fetch_error"] = "esearch failed on form %s" % kind

        if not rec["taxids"]:
            # esearch found nothing under any label form; try the Datasets resolver, which does
            # index retired names. Recorded on the row so the route is never invisible.
            for kind, term in query_forms(sp):
                tid, why = datasets_resolve(term)
                time.sleep(PAUSE)
                rec["queries"].append({"form": "datasets:" + kind, "term": term,
                                       "count": 1 if tid else 0,
                                       "idlist": [tid] if tid else [], "reason": why})
                if tid:
                    rec["matched_form"] = kind
                    rec["taxids"] = [tid]
                    rec["hit_count"] = 1
                    rec["resolver"] = "datasets_v2_taxonomy_name"
                    rec["fetch_error"] = None
                    break

        if rec["taxids"]:
            # Fetch the first id only. Where more than one matched, the crosswalk flags the row
            # as ambiguous; picking among them is not this script's decision.
            root = efetch(rec["taxids"][0])
            time.sleep(PAUSE)
            if root is None:
                rec["fetch_error"] = "efetch failed for taxid %s" % rec["taxids"][0]
            else:
                rec["record"] = parse_record(root)

        with open(path, "w") as fh:
            json.dump(rec, fh, indent=1, sort_keys=True)

        if i % 25 == 0 or i == len(sp_list):
            print("  %d/%d" % (i, len(sp_list)), flush=True)

    print("done", flush=True)


if __name__ == "__main__":
    sys.exit(main())
