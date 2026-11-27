# A1.1 - panel-level reference coverage

**Activity:** A1.1. **Date:** 18 November 2026.

**Frame resolution:** DECISIONS.md Q1, option (c) - both block sets, reported as two separate tables, not merged.

**Unit of analysis:** panel - one target species plus its declared neighbour species. `min_depth` is the smallest number of distinct isolate groups across **all** members, the target included. Verified: `min_depth == min(target_depth, min_neighbour_depth)` on every row with a defined value, and the target is the minimum member in 9 of 52 panels.

**The two frames passed the same screen.** `phase4_locked_test/build_test.py` line 16 is `import build_blocks_full as bb`, and the locked-test builder applies that module's constants: >=10 target isolates, >=5 neighbour isolates, >=2 qualifying neighbour species. The two tables are therefore a replication across two block sets drawn under one screen. They do not measure the screen's effect.

---

## Frame: `gLM-screened locked-test`

**Panels declared:** 22.

| threshold | panels meeting it | fraction |
| ---: | ---: | ---: |
| >= 5 | 19 / 22 | 86.4% |
| >= 12 | 14 / 22 | 63.6% |
| >= 20 | 11 / 22 | 50.0% |
| >= 60 | 4 / 22 | 18.2% |

### Restricted to the 20 panels that form the 8,000-row subsampling grid

| threshold | panels meeting it | fraction |
| ---: | ---: | ---: |
| >= 5 | 18 / 20 | 90.0% |
| >= 12 | 14 / 20 | 70.0% |
| >= 20 | 11 / 20 | 55.0% |
| >= 60 | 4 / 20 | 20.0% |

**Source files.**

- panel membership: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/phase3_freeze/test_blocks_definition.py`
- records counted: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/phase4_locked_test/raw_species_test/*.json`
- grid block list: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json`

**Record note, logged and kept out of every number above.** 148 records in this frame had no usable strain and became single-record isolate groups, which raises depth counts slightly. No panel was excluded for any reason.
---

## Frame: `gLM-screened phase-2 development`

**Panels declared:** 31.

| threshold | panels meeting it | fraction |
| ---: | ---: | ---: |
| >= 5 | 26 / 30 | 86.7% |
| >= 12 | 20 / 30 | 66.7% |
| >= 20 | 14 / 30 | 46.7% |
| >= 60 | 10 / 30 | 33.3% |

1 panel(s) reported `NA` and excluded from the denominator.

### Second reading, for the panel(s) with an unobserved member

- `legionella`: Legionella bozemanae. Its records file exists and contains zero records (`legionella__Legionella_bozemanae.json`), so the species was queried and nothing passed the length and alphabet filter. Whether that is an unobserved depth or a depth of 0 is **not settled here** - OPEN_QUESTIONS Q2.

Under the reading that an unobserved member has depth 0, the panel is included and fails every threshold:

| threshold | panels meeting it | fraction |
| ---: | ---: | ---: |
| >= 5 | 26 / 31 | 83.9% |
| >= 12 | 20 / 31 | 64.5% |
| >= 20 | 14 / 31 | 45.2% |
| >= 60 | 10 / 31 | 32.3% |

### Rank composition

This frame mixes ranks: 30 species-rank panel(s) and 1 subspecies-rank panel(s) (bifidobacterium_longum_subsp). `blocks_definition.py` rule 5 states that species-level and subspecies-level questions are separate strata and the subspecies block "must never be pooled with the species-level blocks in a headline estimate". A1.1's contract says exclude no panel. Both tables are therefore given and neither is called the headline - OPEN_QUESTIONS Q3.

Species-rank panels only:

| threshold | panels meeting it | fraction |
| ---: | ---: | ---: |
| >= 5 | 25 / 29 | 86.2% |
| >= 12 | 20 / 29 | 69.0% |
| >= 20 | 14 / 29 | 48.3% |
| >= 60 | 10 / 29 | 34.5% |

1 panel(s) reported `NA` and excluded from the denominator.

**Source files.**

- panel membership: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/phase2_pilot/blocks_definition.py`
- records counted: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/phase2_pilot/raw_species/*.json`
- grid block list: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json`

**Record note, logged and kept out of every number above.** 357 records in this frame had no usable strain and became single-record isolate groups, which raises depth counts slightly. No panel was excluded for any reason.

---

This file contains no interpretation, no comparison against any target figure, no threshold recommendation, and no smoothing or extrapolation, per the A1.1 output contract.
