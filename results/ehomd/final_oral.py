"""Oral rebuild step 3 - recompute oral coverage, both tiers, both taxonomies."""
import csv, glob, json, os
import numpy as np
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
old = {json.load(open(f))["species"]: json.load(open(f))
       for f in sorted(glob.glob(os.path.join(ROOT, "results", "a1_5", "cov_*.json")))}
new = {r["query_species"]: r for r in csv.DictReader(
    open(os.path.join(ROOT, "results", "oral_rebuild_counts.csv")))}
ranks = json.load(open(os.path.join(ROOT, "results", "ehomd", "taxid_ranks.json")))
oral = [x["species"] for x in csv.DictReader(
    open(os.path.join(ROOT, "habitat_panels", "oral.tsv")), delimiter="\t")
    if float(x["prevalence"]) >= 0.25]
SPECIES_RANK = ("species", "subspecies", "strain")

rec = {}
for s in oral:
    nm_dep = old[s]["complete_genomes"] + old[s]["deposit_16S"]
    nm_gen = old[s]["complete_genomes"]
    tx_dep, eh_gen, egenus, tx_ok = None, None, s.split()[0], False
    if s in new:
        r = new[s]
        eh_gen = int(r["n_genomes_ehomd"]); egenus = r["ehomd_genus"] or egenus
        rk = ranks.get(r["ncbi_taxid"], ["", ""])[1]
        tx_ok = rk in SPECIES_RANK
        if tx_ok:
            tx_dep = int(r["complete_genomes_taxid"]) + int(r["deposit_16S_taxid"])
    rec[s] = {"mp_genus": s.split()[0], "ehomd_genus": egenus,
              "dep_name": nm_dep, "dep_best": max(nm_dep, tx_dep or 0),
              "gen_name": nm_gen, "gen_ehomd": max(nm_gen, eh_gen or 0),
              "taxid_usable": tx_ok}

def cov(gkey, dkey, thr, k=7):
    m = []
    for t in oral:
        nb = [s for s in oral if s != t and rec[s][gkey] == rec[t][gkey]][:k]
        if nb:
            m.append(min([rec[t][dkey]] + [rec[s][dkey] for s in nb]))
    return (100*np.mean(np.array(m) >= thr), len(m)) if m else (float("nan"), 0)

print("ORAL REBUILD. K2 bar 30%%. Deposit threshold >=13, complete-genome >=7 (D41).\n")
print("%-44s %10s %9s %s" % ("variant", "coverage", "panels", "K2"))
variants = [
 ("deposit tier, as built (name query, MetaPhlAn genus)",      "mp_genus",    "dep_name",  13),
 ("deposit tier, taxid-corrected, MetaPhlAn genus",            "mp_genus",    "dep_best",  13),
 ("deposit tier, taxid-corrected, eHOMD genus",                "ehomd_genus", "dep_best",  13),
 ("complete-genome tier, as built",                            "mp_genus",    "gen_name",   7),
 ("complete-genome tier, + eHOMD genomes, MetaPhlAn genus",    "mp_genus",    "gen_ehomd",  7),
 ("complete-genome tier, + eHOMD genomes, eHOMD genus",        "ehomd_genus", "gen_ehomd",  7),
]
for lab, g, d, t in variants:
    v, n = cov(g, d, t)
    print("%-44s %9.1f%% %9d %s" % (lab, v, n, "service" if v >= 30 else "FIRES"))

ch = sum(1 for s in oral if rec[s]["mp_genus"] != rec[s]["ehomd_genus"])
print("\nspecies whose genus differs between MetaPhlAn and eHOMD: %d of %d" % (ch, len(oral)))
print("taxids usable at species rank: %d of %d matched" % (
    sum(1 for s in oral if rec[s]["taxid_usable"]), len(new)))
d = np.array([rec[s]["dep_best"] for s in oral], float)
g = np.array([rec[s]["gen_ehomd"] for s in oral], float)
print("\nper-species depth after rebuild: deposits median %.0f (zero in %d), genomes median %.0f (zero in %d)"
      % (np.median(d), int((d == 0).sum()), np.median(g), int((g == 0).sum())))
