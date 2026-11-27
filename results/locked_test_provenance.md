# Locked-test provenance of the 20 subsampling-grid blocks

**Activity:** provenance query required by `advice_dataset_provenance.md` §2.2 (prospective D18).
**Date:** 18 November 2026. **Run by:** agent. **Decides nothing** — records a fact.
**Unit of analysis:** block (gLM panel). **n = 20** grid blocks, **22** locked-test blocks.

## Question

Do the 20 blocks in the 8,000-row subsampling grid intersect gLM's locked test set?

## Files examined (exact paths, relative to `../gLM/Benchmarking Genomic Embeddings for 16S Discrimination/`)

| File | Role | n |
| --- | --- | --- |
| `benchmarking manuscript/results/step2_reference_incompleteness.json` | the 8,000-row grid | 8,000 rows, 20 distinct `block` |
| `benchmarking manuscript/results/step1c_slices.json` | slice cache the grid was computed from | 20 blocks |
| `benchmarking manuscript/scripts/step1c_amplicon_methods.py` | builds that cache (`build_cache()`, lines 64–70) | — |
| `phase4_locked_test/test_block_summary.json` | locked-test block summary | 22 blocks, 20 with `block_eligible = true` |
| `phase4_locked_test/test_blocks.json` | locked-test slice records | 50,100 rows, 22 distinct `block_id` |
| `phase4_locked_test/raw_species_test/` | raw sequence records read by `build_cache()` | — |
| `phase2_pilot/blocks_full.json` | phase-2 development set | 97,621 rows, 31 distinct `block_id` |
| `phase2_pilot/blocks.json` | phase-2 pilot panels | 10,142 rows, 2 distinct `panel` |
| `phase7_extensions/hard_blocks.json` | phase-7 hard panels | 37,050 rows, 15 distinct `block_id` |

## Result

**The 20 grid blocks are the gLM locked test set.** Not partial overlap — set identity with the
`block_eligible = true` subset.

- `step1c_amplicon_methods.py::build_cache()` reads `phase4_locked_test/test_block_summary.json`,
  selects `block_eligible` blocks, and loads their records from `phase4_locked_test/raw_species_test/`.
  The grid therefore inherits locked-test provenance by construction, not by coincidence.
- grid block set == `step1c_slices.json` block set: **True**
- grid block set == locked-test `block_eligible` set: **True**
- grid ∩ `test_blocks.json` block_ids: **20 / 20**
- grid ∩ `phase2_pilot/blocks_full.json`: **0 / 20**
- grid ∩ `phase2_pilot/blocks.json` panels: **0 / 20**
- grid ∩ `phase7_extensions/hard_blocks.json`: **0 / 20**

The 20 blocks: acetobacteraceae, brucella_ochrobactrum, comamonadaceae, cutibacterium,
flavobacteriaceae, francisella, fusobacterium, granulicatella, leuconostoc, methylobacterium,
nocardia, paenibacillus, porphyromonas, proteus_morganellaceae, rhizobium_agrobacterium,
rothia_micrococcaceae, sphingomonas, stenotrophomonas, streptomyces, veillonella.

In the locked test set but not in the grid (2, ineligible): actinomyces, bartonella.

## Non-locked-test block sets available

| Set | n blocks | Source |
| --- | --- | --- |
| phase-2 development | 31 | `phase2_pilot/blocks_full.json` |
| phase-7 hard panels | 15 | `phase7_extensions/hard_blocks.json` |
| phase-2 pilot panels | 2 | `phase2_pilot/blocks.json` (`cereus_group`, `staph_CoNS`) |

## Two observations recorded without being resolved

1. **The grid's looks at locked-test data already happened under gLM.**
   `step2_reference_incompleteness.py` sits in gLM's own manuscript scripts directory. Re-using
   its 8,000 output rows adds no new look at the locked-test sequences. This bears on how §2.2's
   retroactive-weakening concern applies to the import, and is not a judgement that it does not apply.
2. **A1.1's frame is now an open question**, logged as Q1 in `OPEN_QUESTIONS.md`. A1.1 as written
   computes panel coverage on these 20 blocks, which are both gLM-screened (≥10 target / ≥5
   neighbour isolates) and locked-test. Choosing the frame is a decision under `CLAUDE.md`.

## Frame label implied for every downstream output

`gLM-screened locked-test blocks (n = 20)`. Per prospective D19 this frame may never be quoted
as a general rate.
