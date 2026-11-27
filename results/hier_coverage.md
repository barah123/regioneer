# A1.4 route (c) — random intercept with depth-varying dispersion, leave-one-block-out

**Activity:** A1.4, route (c). **Date:** 19 November 2026. **Frame:** `gLM-screened` (D16, D19).
**Engine:** glmmTMB, 0.1 s per fit. **Resampling:** leave-one-block-out, 20 folds, superseding
the 1,000-split specification (20 blocks make 1,000 random 10/10 splits redundant).
**Files:** `results/hier_coverage.csv` (8,000 held-out rows), `results/hier_model.rds`,
`results/a1_4_route_c.R`, `results/a1_4_route_c_log.txt`.

## Specification, written out in full

Response: `bias_pp` = (ceiling_naive − ceiling_full) × 100, in percentage points of the ceiling.
Depth enters as a 5-level factor, so no functional form is imposed.

```
mean model     bias_pp ~ depth_f + (1 | block)
sigma model    log sigma ~ depth_f          (depth-varying, constant across blocks)
```

Predictive distribution for one observation in an **unseen** block at depth d:

```
y* ~ Normal( mu(d),  tau^2 + sigma^2(d) )
```

where tau is the between-block intercept SD. **This is not complete pooling.** Complete pooling
is sigma(d) alone; this interval carries tau as well. tau ranged from 0.218 to 0.385 pp across
folds.

The interval is a plug-in predictive interval, not a posterior predictive interval: it uses
point estimates of mu, tau and sigma and ignores parameter uncertainty. With 19 blocks per fit
that uncertainty is not negligible, and ignoring it makes the interval slightly too narrow, so
the coverage below is if anything conservative.

## The dispersion model recovers the known dispersion

| depth | predicted sigma | observed SD |
| ---: | ---: | ---: |
| 2 | 4.105 | 4.139 |
| 3 | 3.770 | 3.743 |
| 5 | 2.999 | 3.026 |
| 10 | 2.076 | 2.120 |
| 20 | 1.506 | 1.557 |

Agreement within 0.05 pp at every depth.

## Out-of-sample coverage, held-out block never in the fit

20 folds, 400 held-out rows each, 8,000 rows total.

| statistic | two-sided 95% | one-sided 95% lower |
| --- | ---: | ---: |
| median across folds | 0.9975 | 0.9975 |
| quartiles | 0.9519 / 1.0000 | 0.9475 / 1.0000 |
| mean across folds | 0.9261 | 0.9419 |
| minimum fold | **0.3750** | **0.5725** |
| pooled over all 8,000 rows | 0.9261 | 0.9419 |

**Median interval width: 12.081 pp** (range 3.743 to 16.578).

## The distribution is bimodal, and the statistic chosen decides the verdict

Ten of the twenty folds cover at exactly 1.0000. Four cover badly:

| held-out block | two-sided | one-sided lower |
| --- | ---: | ---: |
| brucella_ochrobactrum | 0.3750 | 0.5725 |
| francisella | 0.6775 | 0.7175 |
| streptomyces | 0.8300 | 0.8800 |
| veillonella | 0.8300 | 0.8775 |

All four are blocks whose truth is not resolvable at one or more spans. The ten folds at 1.0000
include the nine zero-dispersion blocks identified in `results/a1_4_feasibility.md`, where the
bias is identically zero and any interval covers.

So the median is carried by blocks where the estimator cannot err, and the failures fall on the
blocks the tool exists to handle.

## By depth, pooled across folds

| depth | n | two-sided | one-sided lower | median width (pp) | sigma | tau |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2 | 1600 | 0.9087 | 0.9281 | 16.566 | 4.209 | 0.384 |
| 3 | 1600 | 0.9225 | 0.9475 | 15.235 | 3.868 | 0.384 |
| 5 | 1600 | 0.9288 | 0.9338 | 12.131 | 3.071 | 0.384 |
| 10 | 1600 | 0.9231 | 0.9419 | 8.443 | 2.121 | 0.384 |
| 20 | 1600 | 0.9475 | 0.9581 | 6.217 | 1.539 | 0.384 |

## Not judged here

Whether this satisfies K1 is a kill-criterion judgement and is not part of this activity.

One thing the judgement will need first, flagged under D23: **D12's K1 says "out-of-sample
coverage ≥ 0.93" without naming the statistic.** On this result the choice decides the answer.
Median across folds is 0.9975 and mean across folds is 0.9419, both above 0.93; the worst fold
is 0.5725. A1.3's prompt asked for the median; D12 does not say. Logged as OPEN_QUESTIONS Q8.
