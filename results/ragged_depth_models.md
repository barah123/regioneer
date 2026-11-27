# A1.2 - ragged-depth extension: does error track min_depth or mean_depth?

**Activity:** A1.2. **Date:** 18 November 2026. **Seed:** 20261118. **Frame:** `gLM-screened` (DECISIONS.md D16, D19).

## Design

Every species in a panel held at full depth except one, which is thinned to 2, 3, 5, 10 and 20 in turn, rotating across the target and each neighbour. 20 replicates per cell, the same four spans as the original grid. `ceiling_bal` and the resolvable cut of 0.99 are reproduced verbatim from `step2_reference_incompleteness.py`.

**Rows:** 34400. Expected from the contract's formula (sum over panels and spans of members x 5 depths x 20 replicates) = 34,400. Cells skipped: 0.

`min_depth` and `mean_depth` are the realised isolate-group counts per species after thinning, so they are fixed within a cell and vary across cells.

## Unit of analysis for the models

One cell = (panel, span, thinned species, depth). The outcome is that cell's **error rate among the replicates called resolvable** - the share of wrong `resolvable` verdicts, which is the quantity D13's tolerance is defined on.

**Cells with at least one resolvable call: 1250.** 470 cells had no replicate called resolvable and so have no error rate; they are absent from the models and present in the CSV.

## Structural finding - read this before the model table

Among rows called resolvable, `was_correct` is always equal to `resolvable_full`: verified True on all 24156 such rows. `resolvable_full` is a property of the (panel, span) pair alone, fixed before any thinning. So the outcome this activity was asked to model - the error rate among panels called resolvable - is exactly `1 - resolvable_full` for the panel and span, in all 1250 cells with a defined value (0 cells disagree). It carries no information about depth by construction, and that is why both models below fit nothing.

Of the 80 (panel, span) pairs, 53 are genuinely resolvable at full depth and 27 are not. Cell error rates are therefore 0 or 1 and never in between.

Depth does affect whether a **call** is made. Among the 11800 evaluations whose truth is not resolvable, the rate of a wrong `resolvable` call falls with the thinning depth:

| thinning depth | n | rate of a wrong resolvable call |
| ---: | ---: | ---: |
| 2 | 2360 | 0.1818 |
| 3 | 2360 | 0.1712 |
| 5 | 2360 | 0.1335 |
| 10 | 2360 | 0.1085 |
| 20 | 2360 | 0.0856 |

That table is a descriptive breakdown, not a model. Whether the abstention rule's outcome should be defined this way instead is a change of estimand, which is on the never-decide list, so it is logged as OPEN_QUESTIONS Q4 and not acted on here.

## Models

Both are ordinary least squares with an intercept and one predictor, fitted on all 1250 cells. Identical functional form and identical parameter count, so the AIC difference does not depend on which AIC convention is used.

| model | slope | in-sample R² | AIC |
| --- | ---: | ---: | ---: |
| error rate ~ min_depth | -0.000268 | 0.0000 | 497.9 |
| error rate ~ mean_depth | -0.000479 | 0.0027 | 494.6 |

**AIC difference (min_depth minus mean_depth): +3.3.** Lower AIC is the better fit of the two.

## Out-of-sample R², 10/10 block splits

Fitted on 10 panels, evaluated on the 10 held out, over 1000 random splits. The contract says "a 10/10 block split"; any single split is one draw from this distribution, so the distribution is reported instead of one arbitrary split.

| model | median | lower quartile | upper quartile | 5th percentile |
| --- | ---: | ---: | ---: | ---: |
| error rate ~ min_depth | **-0.0428** | -0.1115 | -0.0156 | -0.5843 |
| error rate ~ mean_depth | **-0.0985** | -0.2073 | -0.0380 | -0.9887 |

Per-split difference in out-of-sample R² (min_depth minus mean_depth): median +0.0217, and min_depth is the higher of the two in 73.8% of splits.

## Which statistic fits better, and by how much

- By AIC: **mean_depth**, by 3.3 AIC units.
- By median out-of-sample R²: **min_depth**, by 0.0557 (-0.0428 against -0.0985).

**Both differences are between two models that explain essentially nothing.** In-sample R² is 0.0000 and 0.0027; median out-of-sample R² is -0.0428 and -0.0985, both negative, meaning each model predicts held-out cells worse than the held-out mean does. On this outcome the two statistics are not close to each other so much as both uninformative, for the structural reason given above. No tie is broken and no recommendation is made about which statistic the abstention rule should key on; that is a decision and it is not part of this activity.

## Sources

- slices: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step1c_slices.json`
- original script reproduced from: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/scripts/step2_reference_incompleteness.py`
- species labels: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/phase4_locked_test/raw_species_test/*.json`
- this script: `results/a1_2_ragged_depth.py`
