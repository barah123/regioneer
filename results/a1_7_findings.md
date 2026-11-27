# A1.7 — the effective multiplier of full copy sets, measured

**Date:** 19 November 2026. **Required by:** D20, which dated this activity to 10 December 2026
and required the multiplier to be **measured**, not assumed at either end of 1× to 5–7×.
**Frame:** `gLM-screened locked-test species` (D19). These numbers may not be quoted as a
general rate.

**Files.** `results/genome_16s_copies.csv` (6,157 rows), `results/a1_7_species_copy_summary.csv`,
`results/a1_7_multiplier_curve.csv`, `results/a1_7_multiplier.json`, scripts and raw per-species
JSON in `results/a1_7/`.

## What was collected

94 species queried, **93 with at least one complete RefSeq genome** (*Paenibacillus alvei* has
none, as A1.0 found). **1,368 assemblies, 6,157 16S copies, zero fetch errors.** Only each
assembly's rRNA feature file was downloaded, not whole genomes.

## The copies are far more redundant than their count suggests

| quantity | median | Q1 | Q3 |
| --- | ---: | ---: | ---: |
| 16S copies per genome | 3.95 | 3.00 | 5.91 |
| **distinct** 16S sequences per genome | **1.42** | 1.09 | 3.00 |

A genome's copies collapse to **47%** as many distinct sequences. The raw copy count of four to
seven, which motivated the 5–7× end of D20's range, overstates the information by roughly a
factor of two before any statistical argument is made.

## The multiplier

Two haplotype-discovery curves measured on the same organisms: `single` takes one randomly
chosen copy per genome, which is what the gLM error curve was fitted on; `full` takes every
copy. Discovery is the fraction of a species' total distinct haplotypes seen. 37 species
qualify (≥12 complete genomes and ≥2 haplotypes), 200 replicates per point, seed 20261119.

| organisms sampled | discovery, single | discovery, full | Good-Turing coverage, single | full |
| ---: | ---: | ---: | ---: | ---: |
| 2 | 0.1714 | 0.2257 | 0.3699 | 0.8169 |
| 4 | 0.2378 | 0.3312 | 0.5447 | 0.8416 |
| **6** | 0.2900 | **0.4181** | 0.5952 | 0.8523 |
| 8 | 0.3320 | 0.4914 | 0.6289 | 0.8622 |
| 10 | 0.3688 | 0.5599 | 0.6513 | 0.8670 |
| **12** | **0.4054** | 0.6248 | 0.6661 | 0.8737 |

The single regime reaches 0.4054 discovery at 12 organisms. The full regime reaches that at
**6** organisms.

> **Effective multiplier = 2.00×.**
> **Equivalent threshold in the complete-genome tier = 6.2 organisms**, against 12.4 in the
> tier the curve was fitted on.

This sits at the **low end** of D20's anticipated 1× to 5–7×, and the reason is in the table
above: within-genome copies are largely identical.

## What that does to the 39.4% figure

The figure that prompted D20 was 39.4% of species having ≥12 complete genomes, read against a
threshold derived in a different information regime. At the measured equivalent threshold:

| threshold | species meeting it |
| --- | ---: |
| ≥12 complete genomes (old, wrong tier) | 39.4% |
| ≥7 complete genomes (6.2 rounded up) | **57.4%** |
| ≥6 complete genomes (6.2 rounded down) | **62.8%** |

So the complete-genome tier covers 57 to 63% of species, not 39%. D20's suspicion that the
figure was pessimistic is confirmed, and the correction is substantial but not transformative:
it does not reach the 85.1% of the 16S-isolate tier.

## Two limits on this result

**The discovery curve above 12 organisms is not comparable across n.** Species drop out as n
rises — 37 species contribute at n ≤ 12, 33 at n = 15, 25 at n = 20 — so the apparent dip at
n = 13 and n = 16 to 18 is a change of composition, not a real reversal. The equivalence point
at n = 6 is well inside the stable region and is unaffected.

**Discovery, not error, is what was measured.** D20 asked for the error curve to be refitted on
the complete-genome tier. What is refitted here is the haplotype-discovery curve that drives
the error, because the complete-genome tier has no accompanying resolvability outcome to
regress against — those outcomes exist only for the gLM blocks, on 16S deposits. The multiplier
is therefore an information-equivalence measurement, not a direct error refit. A direct refit
needs resolvability outcomes computed on complete-genome panels, which is Stage 3 and Stage 6
work.
