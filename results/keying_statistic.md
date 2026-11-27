# The keying statistic: both statistics reported, and a pairwise model tested

**Date:** 24 November 2026. **A1.2 status:** re-run 19 November under D22;
`results/ragged_depth_k.csv`, 80,800 rows. This file does not revisit whether it ran.

## 1. Standing sensitivity — both statistics, every habitat

Deposit tier, k = 7, bar 13 (D41), K2 at 30%. **This table is the standing format; neither
column is reported without the other.**

| habitat | `min_depth` | K2 | `mean_depth` | K2 |
| --- | ---: | --- | ---: | --- |
| vaginal | 100.0% | service | 100.0% | service |
| infant gut | 76.5% | service | 100.0% | service |
| skin | 57.1% | service | 100.0% | service |
| adult gut | 40.5% | service | 54.1% | service |
| **oral** | **14.5%** | **refuse** | **77.5%** | **service** |

**Oral is the only habitat whose verdict depends on the choice.** Its median `min_depth` is 2
against a median `mean_depth` of 28, and **87 of 138 panels (63.0%)** lie in the flip zone —
mean at or above the bar, minimum below.

## 2. A pairwise risk model, tested on the ragged grid

The per-pair framing is the right object: a wrong call happens when the target shares a
haplotype with a **specific** neighbour and that haplotype was not observed, so risk lives on
the (target, neighbour) pair rather than on a summary of panel depths.

**Fitted on k = 1 rows** (one species thinned, everything else full), **tested on k = 2 and
k = 3** (16,800 held-out rows), which is a genuine out-of-sample test of the combination rule.

### Finding A — the per-pair framing is supported by an effect neither statistic captures

Wrong-call rate when a single species is thinned:

| thinned depth | 2 | 3 | 5 | 10 | 20 |
| --- | ---: | ---: | ---: | ---: | ---: |
| a **neighbour** thinned | 0.1198 | 0.0929 | 0.0736 | 0.0681 | 0.0648 |
| the **target** thinned | **0.4537** | 0.3889 | 0.3519 | 0.2519 | 0.1611 |

**Thinning the target is about four times as damaging as thinning a neighbour at the same
depth.** Neither `min_depth` nor `mean_depth` distinguishes them: both treat the target as one
member among eight. The per-pair model carries the target's depth into every term, which is
the structural reason it should be preferred.

### Finding B — the product form under-predicts; the union bound is better and conservative

| model | MAE | correlation | bias |
| --- | ---: | ---: | --- |
| product, 1 − Π(1 − p) | 0.0567 | 0.809 | −0.0567, **under-predicts** |
| union bound, Σp | **0.0422** | **0.880** | +0.0422, over-predicts |

The product assumes thinned members are independent. They are not: at depth 20 with three
neighbours thinned the observed rate is 0.1237 against a product prediction of 0.0648. For an
instrument whose value is refusing to over-promise, a model that under-predicts risk errs in
the wrong direction, and the union bound is both more accurate and conservative.

### Finding C — the model cannot be calibrated to the habitat panels' depth range

`p(d)` flattens at **0.065** and does not fall toward zero with depth. That floor is the gLM
blocks' own reference incompleteness at their full depth — their median depth is 24, so
`d = 20` is barely a thinning — and it is not a property of depth.

Aggregating those per-pair risks over a seven-member panel gives a bound near 0.4. **That is
not a finding that no panel is certifiable, and the earlier wording to that effect was wrong.**
Σp is an upper bound, measured above as over-predicting, and it is tight only when the terms
are small and near-disjoint. At per-pair risks of 0.065 it is very loose, so a bound of 0.4
carries almost no information about the true rate.

The correct statement is narrower: **the conservative aggregation is too loose to certify
anything at these per-pair risk levels.** That is a limitation of the bound combined with an
uncalibrated `p(d)`, not a statement about resolvability. **The grid cannot calibrate absolute
risk for panels whose depths run into the hundreds, because no block in it has depth above
about 24.**

This is a limit on the data, not on the model. A calibrated pairwise model needs ragged
subsampling on panels with reference depths in the habitat range, which Stage 6 could produce
and Stage 1 could not.

## 3. What the model does answer: the 87 flip-zone panels

Absolute risk is uncalibrated, but **relative ranking is not affected by a constant floor.**
Oral's 138 panels, grouped by what the two statistics say:

| group | n | median panel size | median P(wrong) | median per-pair risk |
| --- | ---: | ---: | ---: | ---: |
| **flip zone** (mean passes, min fails) | 87 | 7 | **0.710** | **0.1864** |
| both statistics pass | 20 | 7 | 0.533 | 0.1766 |
| both statistics fail | 31 | 3 | 0.454 | 0.1593 |

Panel size is matched between the flip zone and the both-pass group, so the comparison is not a
size artefact.

> **The pairwise model ranks the flip-zone panels as riskier than the panels both statistics
> pass. It sides with `min_depth`, not `mean_depth`.**

**The oral verdict is supported, not overturned.** The mechanism is the one anticipated: oral's
panels hold several very thin members rather than one, the minimum registers only the worst,
and the pairwise model registers all of them — so it is more pessimistic than the minimum
exactly where oral's profile sits.

## 4. What remains open

The pairwise model supports `min_depth` on ranking; it does not replace it, because the floor
prevents absolute calibration. D29's selection stays provisional and Stage 6 remains the point
at which it is settled. The oral verdict is reported with both statistics beside each other,
per section 1.
