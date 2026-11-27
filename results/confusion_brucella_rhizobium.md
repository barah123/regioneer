# The decisive test: the two blocks a fixed threshold gets wrong in opposite directions

**Date:** 24 November 2026. **Script:** `results/unseen_mass_calibrated.py`. **Frame:** `gLM-screened`. **Unit:** one subsampled draw. **Out of sample:** each block's margin is fitted on the other 19 blocks.

A fixed target depth of 13 **refuses brucella**, which reaches tolerance at 5, and **serves rhizobium**, which does not reach it until 115 (D50). One failure costs coverage, the other costs correctness, and a fixed rule cannot avoid both.

Every draw falls in one of four boxes. *Served correctly* and *refused correctly* are right; **served wrongly** is the correctness failure and **refused unnecessarily** is the coverage failure — a draw where the observed data would have given the right verdict and the rule declined to give it.

Each block is shown twice: over **all seven spans**, which is the population a user meets, and over **hard cells only** — the spans where the truth is *not resolvable*, which is the subset D50's crossing depths of 5 and 115 were defined on. The all-cells table is diluted by easy spans and the hard-cells table is the one that tests the rule.

## brucella_ochrobactrum — all cells

Depths 2–12; a fixed threshold of 13 REFUSES it; it reaches tolerance at 5. n = 6300 draws over 63 cell x depth combinations, 100 reps each.

| rule | served correctly | **served wrongly** | **refused unnecessarily** | refused correctly |
| --- | ---: | ---: | ---: | ---: |
| fixed depth rule T=13 | 0.0% | **0.0%** | **99.0%** | 1.0% |
| form 0 | 99.0% | **0.6%** | **0.0%** | 0.4% |
| form A | 99.0% | **0.0%** | **0.0%** | 1.0% |
| form B | 99.0% | **0.6%** | **0.0%** | 0.4% |
| form A2 | 99.0% | **0.0%** | **0.0%** | 1.0% |
| form B2 | 94.6% | **0.6%** | **4.4%** | 0.4% |

## brucella_ochrobactrum — hard cells only

Depths 2–12; a fixed threshold of 13 REFUSES it; it reaches tolerance at 5. n = 6300 draws over 63 cell x depth combinations, 100 reps each.

**Identical to the all-cells table above**: every one of brucella_ochrobactrum's seven spans is a hard cell — its truth is *not resolvable* at all seven. There is no easy stratum to dilute it.

| rule | served correctly | **served wrongly** | **refused unnecessarily** | refused correctly |
| --- | ---: | ---: | ---: | ---: |
| fixed depth rule T=13 | 0.0% | **0.0%** | **99.0%** | 1.0% |
| form 0 | 99.0% | **0.6%** | **0.0%** | 0.4% |
| form A | 99.0% | **0.0%** | **0.0%** | 1.0% |
| form B | 99.0% | **0.6%** | **0.0%** | 0.4% |
| form A2 | 99.0% | **0.0%** | **0.0%** | 1.0% |
| form B2 | 94.6% | **0.6%** | **4.4%** | 0.4% |

## rhizobium_agrobacterium — all cells

Depths 13–125; a fixed threshold of 13 SERVES it; it does not reach tolerance until 115. n = 7700 draws over 77 cell x depth combinations, 100 reps each.

| rule | served correctly | **served wrongly** | **refused unnecessarily** | refused correctly |
| --- | ---: | ---: | ---: | ---: |
| fixed depth rule T=13 | 74.4% | **25.6%** | **0.0%** | 0.0% |
| form 0 | 24.8% | **1.6%** | **49.6%** | 24.0% |
| form A | 57.7% | **3.4%** | **16.7%** | 22.2% |
| form B | 33.9% | **3.7%** | **40.5%** | 21.9% |
| form A2 | 57.7% | **3.4%** | **16.7%** | 22.2% |
| form B2 | 34.3% | **9.6%** | **35.9%** | 20.1% |

## rhizobium_agrobacterium — hard cells only

Depths 13–125; a fixed threshold of 13 SERVES it; it does not reach tolerance until 115. n = 3300 draws over 33 cell x depth combinations, 100 reps each.

| rule | served correctly | **served wrongly** | **refused unnecessarily** | refused correctly |
| --- | ---: | ---: | ---: | ---: |
| fixed depth rule T=13 | 40.3% | **59.7%** | **0.0%** | 0.0% |
| form 0 | 40.3% | **3.7%** | **0.0%** | 56.1% |
| form A | 40.3% | **7.9%** | **0.0%** | 51.8% |
| form B | 40.3% | **8.7%** | **0.0%** | 51.1% |
| form A2 | 40.3% | **7.9%** | **0.0%** | 51.8% |
| form B2 | 41.3% | **8.7%** | **3.0%** | 47.0% |

## Source

- slices: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step1c_slices.json`
