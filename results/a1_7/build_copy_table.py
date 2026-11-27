"""A1.7 step 2a - flatten the fetched copy sets into one tidy table.

One row is one 16S copy from one complete RefSeq genome. This is the unit the complete-genome
tier contributes, as against the gLM tier where one organism contributed one sequence.
"""
import csv, glob, hashlib, json, os

HERE = os.path.dirname(os.path.abspath(__file__))
rows, errors = [], []
for f in sorted(glob.glob(os.path.join(HERE, "copies_*.json"))):
    d = json.load(open(f))
    sp = d["species"]
    if d.get("error"):
        errors.append((sp, d["error"])); continue
    for a in d["assemblies"]:
        if a.get("error"):
            errors.append((sp, a["accession"] + ": " + a["error"])); continue
        for i, c in enumerate(a["copies"]):
            rows.append({
                "species": sp, "assembly": a["accession"], "biosample": a.get("biosample") or "",
                "copy_index": i, "length": c["len"],
                "seq_hash": hashlib.blake2b(c["seq"].encode(), digest_size=10).hexdigest(),
                "query_date": d["query_date"]})

out = os.path.join(HERE, "..", "genome_16s_copies.csv")
with open(out, "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
print("copies: %d   species: %d   assemblies: %d"
      % (len(rows), len({r['species'] for r in rows}), len({r['assembly'] for r in rows})))
print("fetch errors: %d" % len(errors))
for e in errors[:10]:
    print("   ", e)
json.dump(errors, open(os.path.join(HERE, "fetch_errors.json"), "w"))
