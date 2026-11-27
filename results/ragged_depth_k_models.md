# A1.2 re-run under D22 — row-level models, min_depth versus mean_depth

**Activity:** A1.2, re-run. **Date:** 19 November 2026. **Frame:** `gLM-screened` (D16, D19).
**Estimand (D22):** wrong-call rate among evaluations whose truth is **not** resolvable.
**Unit of analysis:** the evaluation (one row = one replicate of one thinning set at one depth
on one panel and span). This is the unit the earlier cell-level aggregation destroyed.

Files: `results/ragged_depth_k.csv` (dataset), `results/a1_2b_row_level.py` (build),
`results/a1_2b_models.R` (fits), `results/a1_2b_models_log.txt` (full output),
`results/a1_2b_models.rds` (fitted objects). `results/ragged_depth.csv` from the original
specification is unchanged.

## Dataset

80,800 rows over 20 panels and 80 (panel, span) pairs: 8,000 with the target thinned alone,
26,400 with one neighbour thinned, 31,200 with two, 15,200 with three. Thinning sets enumerate
the target alone, each neighbour alone, and every pair and triple of neighbours. Seeds come
from a stable blake2b hash, so the dataset reproduces across processes.

## The collinearity objection, tested and rejected

Pearson r(`min_depth`, `mean_depth`) = **0.268** over the original 34,400 rows, **0.223** over
the modelling set here. Pooled within panel, with panel means removed, r = **0.149**. No panel
exceeds 0.49, and 0 of 20 exceed 0.9. `min_depth` explains 7.2% of the variance in
`mean_depth`.

The affine argument assumed a fixed thinned species, giving mean = const + d/n. The constant is
(Σf − f_j)/n and depends on which species j is thinned, and the design already rotates across
j. All 356 (panel, span, `min_depth`) groups hold more than one distinct `mean_depth`, median
spread 21 isolate groups. Separately, `min_depth` equals the thinning depth in only 84.0% of
rows; in the other 16.0% an untouched species is shallower and sets the minimum.

## The k contrast — same minimum, different mean, role held constant

Neighbours only, so the thinned role does not vary. Wrong-call rate:

| thinning depth | k = 1 | k = 2 | k = 3 |
| ---: | ---: | ---: | ---: |
| 2 | 0.1198 | 0.1851 | 0.2246 |
| 3 | 0.0929 | 0.1635 | 0.2167 |
| 5 | 0.0736 | 0.1441 | 0.2026 |
| 10 | 0.0681 | 0.1360 | 0.1605 |
| 20 | 0.0648 | 0.1171 | 0.1237 |

The minimum is the same down each column. The rate roughly doubles from k = 1 to k = 3 at every
depth. Error is therefore not a function of the panel minimum alone. All 127 eligible
(panel, span, `min_depth`) groups span more than one k.

## Models

Logistic, panel random intercept, predictors standardised, fitted on 28,600 rows.
Covariates per D22: `thinned_role` and the thinned species' full depth.

| model | AIC |
| --- | ---: |
| M1 `min_depth` only | 14927.1 |
| M2 `mean_depth` only | 14158.6 |
| M3 both | 14015.4 |
| M4 both + k | 13939.4 |

**AIC difference, M1 − M2: +768.6**, favouring `mean_depth`.

Coefficients in M3 (log-odds, standardised): `min_depth` −0.2495 (z = −11.8),
`mean_depth` −1.2049 (z = −28.8), `thinned_role` target +2.0844 (z = 29.2), thinned species'
full depth +0.4504 (z = 11.1). Both depth statistics remain significant together.

In M4, adding k: `mean_depth` −1.9844, `min_depth` −0.1838, k = 2 −0.4549, k = 3 −1.3843, and
the thinned species' full depth loses significance (+0.0633, p = 0.35). `mean_depth` correlates
0.580 with the thinned species' full depth and −0.206 with k, so these coefficients are not
independent of one another.

## Out-of-sample, on held-out panels — the opposite ordering

**Forced deviation:** conditioning on truth-not-resolvable leaves **8 panels, not 20**, so the
10/10 split carried over from the original A1.2 contract is impossible. D22 itself specifies no
split. Splits are 4/4, 200 of them. Predictions use the
population-level fit with no random effect, which is the correct form for an unseen panel.

| | M1 `min_depth` | M2 `mean_depth` |
| --- | --- | --- |
| held-out log-loss, median [IQR] | **0.4883** [0.3260, 0.8723] | 0.6123 [0.4683, 0.7874] |
| held-out AUC, median [IQR] | **0.7735** [0.6857, 0.8139] | 0.6178 [0.4423, 0.7070] |

Per-split log-loss difference (min − mean): median −0.0991. `min_depth` is the better of the
two in 69.0% of splits.

**The two criteria disagree.** In-sample AIC favours `mean_depth` by 768.6 units. Out-of-sample
performance on unseen panels favours `min_depth` on both log-loss and AUC. A pattern consistent
with this is `mean_depth` carrying panel-specific reference depth — it correlates 0.580 with the
thinned species' full depth and ranges from 6.25 to 142.75 across panels — which fits well
within known panels and does not transfer to new ones, while `min_depth` is bounded by the
thinning depth and is comparable across panels. That is a consistent reading, not a tested
claim.

## Cluster count

The modelling set holds 8 panels, the 12 others having no non-resolvable span. Wrong-call rates
across those 8 range from 0.0018 to 0.5704, and the panel random-effect SD is 1.82 to 3.59 in
log-odds depending on the model. Two panels, `proteus_morganellaceae` (0.4389) and
`rhizobium_agrobacterium` (0.5704), carry most of the errors.

| panel | rows | wrong-call rate | spans not resolvable |
| --- | ---: | ---: | ---: |
| brucella_ochrobactrum | 6000 | 0.0018 | 4 of 4 |
| proteus_morganellaceae | 4500 | 0.4389 | 3 of 4 |
| streptomyces | 4500 | 0.0371 | 3 of 4 |
| francisella | 3200 | 0.0094 | 4 of 4 |
| veillonella | 3200 | 0.1037 | 4 of 4 |
| acetobacteraceae | 2400 | 0.1062 | 3 of 4 |
| methylobacterium | 2400 | 0.0858 | 3 of 4 |
| rhizobium_agrobacterium | 2400 | 0.5704 | 3 of 4 |

## Not decided here

Which statistic the abstention rule keys on. The two criteria point opposite ways and choosing
between them is a decision — logged as OPEN_QUESTIONS Q5 together with the cluster-count
limit, which bears on whether any generalisation claim can rest on 8 panels.
