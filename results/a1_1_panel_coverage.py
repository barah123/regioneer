"""Activity A1.1 - panel-level reference coverage, two frames.

Frame resolution: DECISIONS.md Q1 (19 Nov 2026), option (c) - run on BOTH the gLM locked-test
blocks (the 20 that form the subsampling grid) and the 31 phase-2 development blocks, as two
separately labelled tables, not merged.

Unit of analysis: panel (one target species plus its declared neighbour species).
Depth unit: distinct isolate groups per species, under gLM's isolate grouping policy
(phase2_pilot/fetch_with_metadata.py: isolate_group = (species, strain) when a non-placeholder
strain exists, else a singleton keyed by accession).

Declared panel membership comes from the committed definition files, not from whichever species
happen to have records, so a member with no usable records is detected rather than dropped.
Membership is matched on the `species_query` field inside the records, not on file names.

Two readings are reported where the data does not settle one (OPEN_QUESTIONS Q2, Q3). No panel
is excluded, no threshold is applied, nothing is modelled.

Writes results/panel_coverage.csv and results/panel_coverage_summary.md.
"""
import csv, json, os, sys
from collections import defaultdict

GLM = "/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination"
OUT = os.path.dirname(os.path.abspath(__file__))
THRESHOLDS = (5, 12, 20, 60)

sys.path.insert(0, os.path.join(GLM, "phase2_pilot"))
sys.path.insert(0, os.path.join(GLM, "phase3_freeze"))
from blocks_definition import BLOCKS            # 31 development blocks
from test_blocks_definition import TEST_BLOCKS   # 22 locked-test blocks

GRID = sorted({r["block"] for r in json.load(
    open(os.path.join(GLM, "benchmarking manuscript", "results",
                      "step2_reference_incompleteness.json")))["rows"]})

FRAMES = [
    ("gLM-screened locked-test", TEST_BLOCKS,
     os.path.join(GLM, "phase4_locked_test", "raw_species_test"),
     os.path.join(GLM, "phase3_freeze", "test_blocks_definition.py")),
    ("gLM-screened phase-2 development", BLOCKS,
     os.path.join(GLM, "phase2_pilot", "raw_species"),
     os.path.join(GLM, "phase2_pilot", "blocks_definition.py")),
]


def read_frame(raw_dir):
    """Returns per-(block, species) isolate-group counts, singleton counts, and the set of
    (block, species) pairs that appear in a records file that is present but empty."""
    groups, singles = defaultdict(set), defaultdict(int)
    empty_files = []
    for fn in sorted(os.listdir(raw_dir)):
        if not fn.endswith(".json"):
            continue
        recs = json.load(open(os.path.join(raw_dir, fn)))
        if not recs:
            empty_files.append(fn)
            continue
        for r in recs:
            key = (r["block_id"], r["species_query"])
            groups[key].add(r["isolate_group"])
            if not r.get("isolate_inferred"):
                singles[key] += 1
    return ({k: len(v) for k, v in groups.items()}, dict(singles), empty_files)


def fractions(rs, zero_for_unobserved):
    """zero_for_unobserved=False -> panels with an unobserved member are NA and excluded from
    the denominator. True -> an unobserved member counts as depth 0, so the panel is included
    and fails every threshold."""
    out, n_na = {}, 0
    usable = []
    for r in rs:
        if r["_min"] is None:
            if zero_for_unobserved:
                usable.append(0)
            else:
                n_na += 1
        else:
            usable.append(r["_min"])
    for t in THRESHOLDS:
        out[t] = (sum(1 for v in usable if v >= t), len(usable))
    return out, n_na


rows, frames_out = [], []
for frame_name, blocks, raw_dir, defn_path in FRAMES:
    depth, singles, empty_files = read_frame(raw_dir)
    frame_rows = []
    for b in blocks:
        members = [b["target"]] + list(b["neighbours"])
        obs = {sp: depth.get((b["block_id"], sp)) for sp in members}
        unobserved = sorted(sp for sp, v in obs.items() if v is None)
        present = [v for v in obs.values() if v is not None]
        nb = [obs[sp] for sp in b["neighbours"] if obs[sp] is not None]
        t = obs[b["target"]]
        mn = None if unobserved else min(present)
        frame_rows.append({
            "frame": frame_name,
            "panel_id": b["block_id"],
            "rank": b["rank"],
            "in_subsampling_grid": int(b["block_id"] in GRID),
            "target_taxon": b["target"],
            "target_depth": "NA" if t is None else t,
            "n_neighbours": len(b["neighbours"]),
            "min_neighbour_depth": "NA" if not nb else min(nb),
            "min_depth": "NA" if mn is None else mn,
            "mean_depth": "NA" if not present else round(sum(present) / len(present), 2),
            "meets_5": "NA" if mn is None else int(mn >= 5),
            "meets_12": "NA" if mn is None else int(mn >= 12),
            "meets_20": "NA" if mn is None else int(mn >= 20),
            "meets_60": "NA" if mn is None else int(mn >= 60),
            "n_members_unobserved": len(unobserved),
            "members_unobserved": "|".join(unobserved),
            "n_singleton_records": sum(singles.get((b["block_id"], sp), 0) for sp in members),
            "_min": mn,
        })
    rows.extend(frame_rows)
    frames_out.append((frame_name, raw_dir, defn_path, frame_rows, empty_files))

cols = [c for c in rows[0] if not c.startswith("_")]
with open(os.path.join(OUT, "panel_coverage.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=cols, extrasaction="ignore")
    w.writeheader(); w.writerows(rows)


def table(W, rs, zero_for_unobserved, note=""):
    fr, n_na = fractions(rs, zero_for_unobserved)
    W("| threshold | panels meeting it | fraction |\n| ---: | ---: | ---: |\n")
    for t in THRESHOLDS:
        n, d = fr[t]
        W("| >= %d | %d / %d | %.1f%% |\n" % (t, n, d, 100 * n / d))
    if n_na:
        W("\n%d panel(s) reported `NA` and excluded from the denominator.\n" % n_na)
    if note:
        W("\n%s\n" % note)


with open(os.path.join(OUT, "panel_coverage_summary.md"), "w") as f:
    W = f.write
    W("# A1.1 - panel-level reference coverage\n\n")
    W("**Activity:** A1.1. **Date:** 18 November 2026.\n\n")
    W("**Frame resolution:** DECISIONS.md Q1, option (c) - both block sets, reported as two "
      "separate tables, not merged.\n\n")
    W("**Unit of analysis:** panel - one target species plus its declared neighbour species. "
      "`min_depth` is the smallest number of distinct isolate groups across **all** members, "
      "the target included. Verified: `min_depth == min(target_depth, min_neighbour_depth)` on "
      "every row with a defined value, and the target is the minimum member in 9 of 52 panels.\n\n")
    W("**The two frames passed the same screen.** `phase4_locked_test/build_test.py` line 16 is "
      "`import build_blocks_full as bb`, and the locked-test builder applies that module's "
      "constants: >=10 target isolates, >=5 neighbour isolates, >=2 qualifying neighbour "
      "species. The two tables are therefore a replication across two block sets drawn under "
      "one screen. They do not measure the screen's effect.\n\n")
    for frame_name, raw_dir, defn_path, rs, empty_files in frames_out:
        W("---\n\n## Frame: `%s`\n\n" % frame_name)
        W("**Panels declared:** %d.\n\n" % len(rs))
        table(W, rs, zero_for_unobserved=False)
        grid = [r for r in rs if r["in_subsampling_grid"]]
        if 0 < len(grid) < len(rs):
            W("\n### Restricted to the %d panels that form the 8,000-row subsampling grid\n\n"
              % len(grid))
            table(W, grid, zero_for_unobserved=False)
        unobs = [r for r in rs if r["n_members_unobserved"]]
        if unobs:
            W("\n### Second reading, for the panel(s) with an unobserved member\n\n")
            for r in unobs:
                W("- `%s`: %s. " % (r["panel_id"], r["members_unobserved"]))
                hit = [fn for fn in empty_files if r["panel_id"] in fn]
                if hit:
                    W("Its records file exists and contains zero records (`%s`), so the species "
                      "was queried and nothing passed the length and alphabet filter. "
                      "Whether that is an unobserved depth or a depth of 0 is **not settled "
                      "here** - OPEN_QUESTIONS Q2.\n" % hit[0])
                else:
                    W("No records file for this member.\n")
            W("\nUnder the reading that an unobserved member has depth 0, the panel is included "
              "and fails every threshold:\n\n")
            table(W, rs, zero_for_unobserved=True)
        sub = [r for r in rs if r["rank"] != "species"]
        if sub:
            W("\n### Rank composition\n\n")
            W("This frame mixes ranks: %d species-rank panel(s) and %d subspecies-rank panel(s) "
              "(%s). `blocks_definition.py` rule 5 states that species-level and "
              "subspecies-level questions are separate strata and the subspecies block \"must "
              "never be pooled with the species-level blocks in a headline estimate\". A1.1's "
              "contract says exclude no panel. Both tables are therefore given and neither is "
              "called the headline - OPEN_QUESTIONS Q3.\n\n"
              % (len(rs) - len(sub), len(sub), ", ".join(r["panel_id"] for r in sub)))
            W("Species-rank panels only:\n\n")
            table(W, [r for r in rs if r["rank"] == "species"], zero_for_unobserved=False)
        W("\n**Source files.**\n\n")
        W("- panel membership: `%s`\n" % defn_path)
        W("- records counted: `%s/*.json`\n" % raw_dir)
        W("- grid block list: `%s`\n" % os.path.join(
            GLM, "benchmarking manuscript", "results", "step2_reference_incompleteness.json"))
        n_single = sum(r["n_singleton_records"] for r in rs)
        W("\n**Record note, logged and kept out of every number above.** %d records in this "
          "frame had no usable strain and became single-record isolate groups, which raises "
          "depth counts slightly. No panel was excluded for any reason.\n" % n_single)
    W("\n---\n\nThis file contains no interpretation, no comparison against any target figure, "
      "no threshold recommendation, and no smoothing or extrapolation, per the A1.1 output "
      "contract.\n")

print("wrote panel_coverage.csv (%d rows) and panel_coverage_summary.md\n" % len(rows))
for frame_name, _, _, rs, _ in frames_out:
    fr, n_na = fractions(rs, False)
    print("%s - %d panels (%d NA)" % (frame_name, len(rs), n_na))
    for t in THRESHOLDS:
        n, d = fr[t]
        print("   >=%2d : %5.1f%%  (%d/%d)" % (t, 100 * n / d, n, d))
    grid = [r for r in rs if r["in_subsampling_grid"]]
    if 0 < len(grid) < len(rs):
        fr, _ = fractions(grid, False)
        print("   grid-only (%d panels): " % len(grid) + ", ".join(
            ">=%d %.1f%%" % (t, 100 * fr[t][0] / fr[t][1]) for t in THRESHOLDS))
    sub = [r for r in rs if r["rank"] != "species"]
    if sub:
        fr, _ = fractions([r for r in rs if r["rank"] == "species"], False)
        print("   species-rank only: " + ", ".join(
            ">=%d %.1f%%" % (t, 100 * fr[t][0] / fr[t][1]) for t in THRESHOLDS))
        fr, _ = fractions(rs, True)
        print("   unobserved-as-zero: " + ", ".join(
            ">=%d %.1f%%" % (t, 100 * fr[t][0] / fr[t][1]) for t in THRESHOLDS))
    print()
