"""Oral rebuild step 1 - map oral habitat species to eHOMD taxa.

Five matching rules, each recorded on the row so the mapping is auditable. Name-string
matching alone fails on three real conditions present in this data:
  - HMT-numbered unnamed taxa whose genus was reclassified
    (Leptotrichia sp. oral taxon 215 is Pseudoleptotrichia in eHOMD)
  - epithet suffixes (Fusobacterium nucleatum is nucleatum_sensu_stricto)
  - wholesale genus reclassification (Prevotella salivae is Segatella salivae)

Epithet-only matching is deliberately NOT used: it produced a false hit, mapping
Prevotella oris to Actinomyces oris, which are different organisms sharing an epithet.
Genus synonyms are taken from eHOMD's own Synonyms field instead.
"""
import csv, json, os, re
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
lines = open(os.path.join(HERE, "HOMD_taxon_table_v4.2.csv")).read().split("\n")
rows = [r for r in csv.DictReader(lines[1:], delimiter="\t") if r.get("HMT-ID")]
ng = lambda r: len([g for g in (r.get("Genome IDs") or "").split("|") if g.strip()])

by_hmt, by_name, by_gen_ep, by_syn = {}, {}, {}, {}
for r in rows:
    m = re.search(r"HMT-?(\d+)", r["HMT-ID"])
    if m: by_hmt[m.group(1)] = r
    g, sp = (r.get("Genus") or "").strip(), (r.get("Species") or "").strip()
    ep = sp.split("_")[0].lower()
    if g and sp:
        by_name.setdefault(("%s %s" % (g, sp)).lower(), r)
        by_gen_ep.setdefault((g.lower(), ep), r)
    for s in (r.get("Synonyms") or "").split("|"):
        s = s.strip()
        gm = re.match(r"^Genus:\s*([A-Z][a-z]+)$", s)
        if gm and ep:
            by_syn.setdefault(("%s %s" % (gm.group(1), ep)).lower(), r)
        elif re.match(r"^[A-Z][a-z]+ [a-z]+$", s):
            by_syn.setdefault(s.lower(), r)

oral = [x["species"] for x in csv.DictReader(
    open(os.path.join(ROOT, "habitat_panels", "oral.tsv")), delimiter="\t")
    if float(x["prevalence"]) >= 0.25]

out, unmatched = [], []
for s in oral:
    clean = s.replace("[", "").replace("]", "")
    r = rule = None
    m = re.search(r"(?:oral taxon|HMT-?)\s*(\d+)", clean)
    if m and m.group(1) in by_hmt:
        r, rule = by_hmt[m.group(1)], "HMT number"
    if r is None and clean.lower() in by_name:
        r, rule = by_name[clean.lower()], "exact name"
    if r is None and clean.lower() in by_syn:
        r, rule = by_syn[clean.lower()], "eHOMD synonym"
    if r is None and len(clean.split()) >= 2:
        k = (clean.split()[0].lower(), clean.split()[1].lower())
        if k in by_gen_ep:
            r, rule = by_gen_ep[k], "genus+epithet"
    if r is None:
        unmatched.append(s); continue
    out.append({"query_species": s, "hmt_id": r["HMT-ID"],
                "ehomd_genus": (r.get("Genus") or "").strip(),
                "ehomd_name": ("%s %s" % (r.get("Genus", ""), r.get("Species", ""))).strip(),
                "ncbi_taxid": (r.get("NCBI Taxon ID") or "").strip(),
                "n_genomes_ehomd": ng(r), "match_rule": rule,
                "genus_changed": int((r.get("Genus") or "").strip().lower()
                                     != clean.split()[0].lower())})

with open(os.path.join(ROOT, "results", "oral_ehomd_mapping.csv"), "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(out[0])); w.writeheader(); w.writerows(out)

print("oral species: %d   matched: %d (%.1f%%)" % (len(oral), len(out), 100*len(out)/len(oral)))
for k, v in sorted(Counter(o["match_rule"] for o in out).items(), key=lambda x: -x[1]):
    print("   by %-16s %d" % (k, v))
print("unmatched: %d" % len(unmatched))
print()
ch = [o for o in out if o["genus_changed"]]
print("GENUS RECLASSIFIED since the MetaPhlAn name: %d of %d matched (%.1f%%)"
      % (len(ch), len(out), 100*len(ch)/len(out)))
for o in ch[:12]:
    print("   %-36s -> %s" % (o["query_species"], o["ehomd_name"]))
print()
gz = [o for o in out if o["n_genomes_ehomd"] == 0]
print("eHOMD genome counts: median %d, zero for %d of %d"
      % (sorted(o["n_genomes_ehomd"] for o in out)[len(out)//2], len(gz), len(out)))
print("matched rows with a usable NCBI taxid: %d"
      % sum(1 for o in out if o["ncbi_taxid"] and o["ncbi_taxid"] != "0"))
