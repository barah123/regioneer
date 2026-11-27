# Calibrating the unseen-mass rule to the 10% tolerance

**Date:** 24 November 2026. **Script:** `results/unseen_mass_calibrated.py`. **Seed:** 20261124.

**Unit of analysis:** one subsampled draw of a block x span cell at a given target depth. **Frame:** `gLM-screened` (D16, D19). **Taxonomy version:** gLM block definitions, unchanged. **n:** 240400 draws over 140 cells in 20 blocks, 100 reps each; 95 of 140 cells are truly resolvable.

Error is measured **out of sample**: the margin applied to a block is fitted on the other 19 blocks only. **Nothing here is adopted** — that is a decision for the project lead.

## 1. What replaces what

The gate test compared a conservative **point estimate** of unseen mass against 0.01. That asks *am I sure there is no hidden collision*; D13 asks *am I 90% sure*. The replacement is A1.3's own construction pointed the other way — A1.3 bounded the ceiling from below, this bounds unseen mass from above.

| form | upper bound | lower bound | what it is |
| --- | --- | --- | --- |
| 0 | `est_GT` | none | the gate test's point estimate, unchanged |
| A | `q90(d)` | none | pooled calibrated margin, no Good-Turing term |
| B | `est_GT + r90(d)` | none | Good-Turing plus a calibrated residual margin |
| A2 | `q90(d)` | `q10(d)` | A, with the second verdict branch guarded too |
| B2 | `est_GT + r90(d)` | `est_GT + r10(d)` | B, likewise |

`q90(d)` is the 90th percentile of the hidden deficit `H = deficit_full - deficit_observed` at depth `d`; `r90(d)` the 90th percentile of `H - est_GT`. The 90th and 10th percentiles are **set by D13's 10% tolerance, not tuned**.

A rule issues **resolvable** when `observed deficit + upper < 0.01`, **not resolvable** when `observed deficit + lower >= 0.01`, and **abstains** otherwise. The one-sided forms have `lower = 0`, which collapses the second condition to `observed deficit >= 0.01` — the form every earlier rule in this project has used.

## 2. Pooled out-of-sample result

| rule | answers | error among answers | error on "resolvable" | error on "not resolvable" |
| --- | ---: | ---: | ---: | ---: |
| naive (no bound) | 100.0% | **8.91%** | 10.36% | 4.34% |
| fixed depth rule T=13 | 47.6% | **5.72%** | 5.50% | 6.29% |
| form 0 | 46.4% | **5.21%** | 6.16% | 4.34% |
| form A | 50.0% | **4.08%** | 3.85% | 4.34% |
| form B | 49.8% | **4.97%** | 5.55% | 4.34% |
| form A2 | 49.2% | **3.77%** | 3.85% | 3.67% |
| form B2 | 45.7% | **5.32%** | 5.55% | 5.01% |

D13 permits 10 per cent. Every rule in the table is inside it **pooled**, including the naive rule at 8.91%. The pooled figure is not the operative one — see sections 3 and 4.

## 3. The "not resolvable" branch was never guarded, and it is not safe

A1.3's documentation states the subsampled ceiling is optimistic *"because haplotypes that were not observed cannot be seen to collide"*. **That is true of a haplotype's presence and false of its weight.** A surviving haplotype's frequency `a/(2d)` is estimated with noise in both directions, and the ceiling is a weighted quantity, so the observed deficit can overstate the truth as well as understate it.

The 8,000-row grid says so directly, and it has said so since A1.3 ran:

| quantity | value | source |
| --- | ---: | --- |
| share of grid rows with **negative** bias | **31.5%** | `step2_reference_incompleteness.json`, 8,000 rows |
| grid mean bias, depth 2 / 3 / 5 / 10 / 20 | +0.0005 / +0.0019 / -0.0003 / -0.0006 / -0.0007 | same file, `summary.bias_by_depth` |
| share of **this file's** draws with negative `H` | 8.7% | this script, 240400 draws |

The two shares differ because this script thins the **target only** (D49's target-depth field) while the grid thins **all species**, adding neighbour-side noise. The upper tails agree closely, and the upper tail is what the bound is fitted on — `q90(H)` here against the grid's, at the five shared depths:

| depth | this file | 8,000-row grid |
| ---: | ---: | ---: |
| 2 | 0.0332 | 0.0332 |
| 3 | 0.0332 | 0.0315 |
| 5 | 0.0203 | 0.0243 |
| 10 | 0.0161 | 0.0167 |
| 20 | 0.0065 | 0.0074 |

**Consequence.** The subsampled ceiling is approximately unbiased, not optimistic. A1.3's *bound* is unaffected — it is one-sided and its coverage was measured rather than assumed — but the sentence explaining it is wrong, and that sentence is the premise behind treating a "not resolvable" verdict as safe. Measured here, an unguarded "not resolvable" verdict is wrong **4.3% of the time overall, and 17.2% at its worst depth (50)**. The error is concentrated in two blocks, *sphingomonas* and *stenotrophomonas*, whose truth is resolvable but whose thinned target overstates the deficit.

| depth | share of "not resolvable" calls that are wrong | n such calls |
| ---: | ---: | ---: |
| 2 | 0.8% | 2303 |
| 3 | 1.0% | 2502 |
| 4 | 1.6% | 2764 |
| 5 | 1.6% | 2853 |
| 6 | 2.2% | 3000 |
| 7 | 2.5% | 3134 |
| 8 | 2.3% | 3244 |
| 10 | 2.7% | 3378 |
| 12 | 3.1% | 3542 |
| 13 | 3.6% | 3612 |
| 15 | 4.1% | 3720 |
| 20 | 4.8% | 3991 |
| 25 | 7.1% | 3539 |
| 30 | 9.3% | 3180 |
| 40 | 11.8% | 3390 |
| 50 | 17.2% | 2819 |
| 65 | 3.0% | 1966 |
| 80 | 0.0% | 1874 |
| 100 | 0.0% | 1913 |
| 125 | 0.0% | 1289 |

## 4. By depth

Each cell is *answers% / error%*; `*` marks an error rate above D13's 10%. `cal` is the median number of cells available to fit the margin, which shrinks with depth because a cell can only be thinned to a depth below its own target count.

| depth | naive | fixed T=13 | form 0 | form A | form B | form A2 | form B2 | cells | cal |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2 | 100% / 16.0%\* | 0% / -- | 44% / 15.0%\* | 16% / 0.8% | 42% / 10.9%\* | 16% / 0.8% | 35% / 14.8%\* | 140 | 133 |
| 3 | 100% / 14.6%\* | 0% / -- | 37% / 11.2%\* | 18% / 1.0% | 37% / 11.2%\* | 18% / 1.0% | 29% / 15.1%\* | 140 | 133 |
| 4 | 100% / 13.0%\* | 0% / -- | 37% / 9.3% | 20% / 1.6% | 37% / 9.3% | 20% / 1.6% | 31% / 12.7%\* | 140 | 133 |
| 5 | 100% / 12.4%\* | 0% / -- | 35% / 7.4% | 20% / 1.6% | 35% / 7.4% | 20% / 1.6% | 30% / 10.5%\* | 140 | 133 |
| 6 | 100% / 11.6%\* | 0% / -- | 34% / 6.6% | 21% / 2.2% | 34% / 6.6% | 21% / 2.2% | 29% / 9.5% | 140 | 133 |
| 7 | 100% / 10.9%\* | 0% / -- | 34% / 5.8% | 22% / 2.5% | 34% / 5.8% | 22% / 2.5% | 30% / 8.6% | 140 | 133 |
| 8 | 100% / 10.0%\* | 0% / -- | 34% / 5.3% | 23% / 2.3% | 34% / 5.3% | 23% / 2.3% | 30% / 7.8% | 140 | 133 |
| 10 | 100% / 9.3% | 0% / -- | 33% / 4.5% | 25% / 6.4% | 33% / 4.5% | 25% / 6.4% | 31% / 7.1% | 140 | 133 |
| 12 | 100% / 8.4% | 0% / -- | 33% / 4.5% | 31% / 12.3%\* | 33% / 4.5% | 31% / 12.3%\* | 31% / 6.9% | 140 | 133 |
| 13 | 100% / 8.2% | 100% / 8.2% | 33% / 4.4% | 31% / 11.6%\* | 33% / 4.4% | 31% / 11.6%\* | 32% / 6.9% | 140 | 133 |
| 15 | 100% / 7.8% | 100% / 7.8% | 33% / 4.7% | 32% / 11.9%\* | 33% / 4.7% | 32% / 11.9%\* | 32% / 6.5% | 140 | 133 |
| 20 | 100% / 6.4% | 100% / 6.4% | 36% / 4.4% | 97% / 4.1% | 38% / 4.4% | 97% / 4.1% | 35% / 4.4% | 140 | 133 |
| 25 | 100% / 6.1% | 100% / 6.1% | 38% / 5.9% | 97% / 3.7% | 53% / 5.4% | 95% / 3.8% | 48% / 3.4% | 125 | 118 |
| 30 | 100% / 6.8% | 100% / 6.8% | 47% / 6.3% | 96% / 4.2% | 72% / 5.5% | 94% / 4.3% | 66% / 2.9% | 105 | 98 |
| 40 | 100% / 6.7% | 100% / 6.7% | 74% / 5.4% | 97% / 4.5% | 94% / 4.8% | 94% / 4.6% | 88% / 1.5% | 105 | 98 |
| 50 | 100% / 7.6% | 100% / 7.6% | 92% / 5.6% | 97% / 5.6% | 95% / 5.9% | 89% / 1.5% | 89% / 1.9% | 98 | 91 |
| 65 | 100% / 2.8% | 100% / 2.8% | 87% / 0.8% | 92% / 1.7% | 93% / 1.6% | 88% / 1.0% | 91% / 2.1% | 91 | 84 |
| 80 | 100% / 1.5% | 100% / 1.5% | 91% / 0.0% | 100% / 1.5% | 94% / 0.7% | 98% / 1.5% | 92% / 1.3% | 83 | 76 |
| 100 | 100% / 1.1% | 100% / 1.1% | 93% / 0.1% | 100% / 1.1% | 96% / 0.2% | 100% / 1.1% | 92% / 0.4% | 82 | 75 |
| 125 | 100% / 0.3% | 100% / 0.3% | 91% / 0.0% | 100% / 0.3% | 97% / 0.0% | 100% / 0.3% | 86% / 0.0% | 35 | 28 |

## 5. The structural limit: a pooled margin cannot speak below depth 20

The margin is a single number per depth. When it exceeds the entire tolerance, `observed deficit + margin < 0.01` is unsatisfiable for **every** panel, however clean, and the rule is mute by construction — not reluctant, mute.

| depth | `q90(H)` pooled | range across the 20 folds | `q10(H)` | median `est_GT` | can a pooled rule ever say "resolvable"? |
| ---: | ---: | ---: | ---: | ---: | --- |
| 2 | 0.0332 | 0.0179 – 0.0332 | 0.0000 | 0.2500 | **no** |
| 3 | 0.0332 | 0.0179 – 0.0332 | 0.0000 | 0.0833 | **no** |
| 4 | 0.0244 | 0.0161 – 0.0244 | 0.0000 | 0.0833 | **no** |
| 5 | 0.0203 | 0.0161 – 0.0244 | 0.0000 | 0.0667 | **no** |
| 6 | 0.0203 | 0.0137 – 0.0203 | 0.0000 | 0.0556 | **no** |
| 7 | 0.0179 | 0.0130 – 0.0183 | 0.0000 | 0.0476 | **no** |
| 8 | 0.0179 | 0.0130 – 0.0179 | 0.0000 | 0.0417 | **no** |
| 10 | 0.0161 | 0.0088 – 0.0161 | 0.0000 | 0.0333 | **no** |
| 12 | 0.0130 | 0.0065 – 0.0137 | 0.0000 | 0.0278 | **no** |
| 13 | 0.0130 | 0.0065 – 0.0134 | 0.0000 | 0.0269 | **no** |
| 15 | 0.0120 | 0.0065 – 0.0130 | 0.0000 | 0.0238 | **no** |
| 20 | 0.0065 | 0.0055 – 0.0065 | 0.0000 | 0.0183 | yes |
| 25 | 0.0055 | 0.0052 – 0.0060 | -0.0021 | 0.0150 | yes |
| 30 | 0.0065 | 0.0053 – 0.0065 | -0.0034 | 0.0125 | yes |
| 40 | 0.0046 | 0.0039 – 0.0046 | -0.0022 | 0.0096 | yes |
| 50 | 0.0046 | 0.0033 – 0.0046 | -0.0035 | 0.0076 | yes |
| 65 | 0.0036 | 0.0000 – 0.0038 | -0.0017 | 0.0059 | yes |
| 80 | 0.0017 | 0.0000 – 0.0022 | -0.0016 | 0.0049 | yes |
| 100 | 0.0000 | 0.0000 – 0.0000 | -0.0004 | 0.0040 | yes |
| 125 | 0.0000 | 0.0000 – 0.0000 | -0.0002 | 0.0033 | yes |

Pooled `q90(H)` first falls below the 0.01 tolerance at depth 20, and stays below. Below that — depths 2, 3, 4, 5, 6, 7, 8, 10, 12, 13, 15 — a panel-blind rule cannot issue a "resolvable" verdict at all.

**This is the sharper statement of the gate test's cliff.** The gate test called it Good-Turing instability. It is not. One draw in ten at low depth hides more deficit than the entire 0.01 budget, so no rule keyed on depth alone can speak there at a 10 per cent tolerance, whatever estimator sits inside it. Only a **panel-specific** term can, and forms 0 and B do speak there, using the panel's own frequency spectrum.

**The Good-Turing term is far larger than the quantity it estimates.** Its median is 0.2500 at depth 2, 0.0269 at depth 13, 0.0183 at depth 20 — 25.0x, 2.7x, 1.8x the whole tolerance. And `r90(d)`, the 90th percentile of what it fails to cover, is at or below zero at every depth measured (0.0000 at depth 3, -0.0009 at depth 20, -0.0027 at depth 100): the point estimate already sits above the 90th percentile of the hidden deficit everywhere. **That is the over-conservatism the error column pointed at, measured directly rather than inferred from the error column.**

**The margin is not stable across folds.** The range column above is the spread of `q90(d)` over the 20 leave-one-block-out fits. Removing one block of seven cells moves it materially, because the hidden deficit is a spike at zero with a thin right tail and the 90th percentile sits in that tail. Any freeze of a pooled margin would be freezing a quantity this unstable.

## 6. The depth 12–15 anomaly is the validation scheme, not the rule

Form A's error exceeds 10 per cent at depths 12, 13 and 15 — the depths bracketing the current threshold of 13 — and nowhere else. The cause is not the rule.

The margin is a **tail percentile**, and the tail is carried by four blocks out of twenty: *veillonella*, *francisella*, *acetobacteraceae*, *streptomyces*. Leave-one-block-out therefore drops the margin below 0.01 for exactly those four — **un-muting the rule for the block whose own hidden deficit is largest**, which is the one case where speaking is least safe.

| held-out block | `q90` at d=10 | d=12 | d=13 | d=15 | form A spoke | wrong |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| acetobacteraceae | 0.0130 | 0.0088 | 0.0088 | 0.0088 | 1127 | **527 (47%)** |
| francisella | 0.0088 | 0.0065 | 0.0078 | 0.0065 | 15 | **15 (100%)** |
| streptomyces | 0.0151 | 0.0088 | 0.0088 | 0.0065 | 946 | **413 (44%)** |
| veillonella | 0.0088 | 0.0065 | 0.0065 | 0.0065 | 355 | **355 (100%)** |
| *pooled, all 20 blocks* | 0.0161 | 0.0130 | 0.0130 | 0.0120 | — | — |

For the other sixteen blocks the margin stays above 0.01 and form A stays mute, as section 5 says it must. **The two focal blocks are not affected**: brucella's and rhizobium's leave-one-out margins sit at the common value, so neither confusion table in `results/confusion_brucella_rhizobium.md` is contaminated by this.

**What it means for Stage 6.** A 90th percentile over twenty blocks rests on about two blocks' worth of rows. Any margin fitted this way is unstable to which blocks are in the set, and unstable in the direction that hurts. This is a **count** requirement on the curated evaluation set, separate from the depth and raggedness requirements already recorded, and it is not satisfied by twenty blocks.

## 7. 10/10 random block splits (A1.3's own design)

| form | answers, median (5th pct) | error, median (95th pct) |
| --- | ---: | ---: |
| form A | 51.8% (35.8%) | 4.35% (10.38%) |
| form B | 51.1% (38.7%) | 5.03% (7.98%) |
| form A2 | 51.1% (35.2%) | 3.86% (10.39%) |
| form B2 | 46.8% (35.8%) | 5.03% (10.24%) |

200 splits, calibrating on ten blocks rather than nineteen. The 95th percentile of error is the figure to read against D13, not the median — and for forms A, A2 and B2 it sits at or just above 10 per cent, for the reason section 6 gives.

## 8. What is not established

- **Nothing is adopted.** Choosing among forms 0, A, B, A2 and B2 is a method choice and belongs to the project lead. Logged as an open question.
- The margin is keyed on **depth alone**. Whether a key that also reads a panel-observable quantity would close the sub-20 gap is untested.
- The margin's own sampling error is not accounted for. Section 6 shows it is the binding problem at the depths that matter, and nothing here corrects for it.
- At depth 125 only 28 cells remain to fit the margin, against 133 at depth 2. The high-depth rows are thin.
- Still not applied to the habitat panels; that needs Stage 3 sequences.

## Source

- slices: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step1c_slices.json`
- species map: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/phase4_locked_test/raw_species_test`
- grid cross-check: `step2_reference_incompleteness.json`
- the gate test this extends: `results/unseen_mass.py`, `results/unseen_mass_gate.md`
