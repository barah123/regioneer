# A1.3 - one-sided 95% lower confidence bound on the ambiguity ceiling

**Activity:** A1.3. **Date:** 18 November 2026. **Seed:** 20261118.

**Unit of analysis:** one split of the 20 blocks into 10 calibration and 10 held-out blocks. Coverage within a split is measured over that split's held-out rows.
**Frame:** `gLM-screened` (DECISIONS.md D16, D19). **n splits:** 1000. **Rows per split:** 4000 held out, 4000 used for calibration.

## Bound

Fitted on calibration blocks only, keyed on depth:

```
q(d) = 95th percentile of (ceiling_naive - ceiling_full) among calibration rows at depth d
L    = ceiling_naive - q(d)
```

A held-out row is covered when `ceiling_full >= L`. The form was fixed before any held-out coverage was computed and was not adjusted afterwards.

## Result - distribution of out-of-sample one-sided coverage

| statistic | value |
| --- | ---: |
| median | **0.9507** |
| lower quartile | 0.9065 |
| upper quartile | 0.9730 |
| 5th percentile | 0.8169 |
| minimum | 0.6803 |
| maximum | 1.0000 |
| mean (reported only to show the left skew; the median above is the statistic this activity reports) | 0.9311 |

Nominal coverage is 0.95. Plot: `results/onesided_coverage.png`, with 0.95 marked.

No split was dropped. Two-sided coverage was not computed. Whether this result meets any threshold is not assessed here; K1 lives in DECISIONS.md D12 and applying it is not part of this activity.

## Beyond the output contract, logged and flagged

The two tables below were not requested by A1.1-A1.6's contracts. They are reported because the bound is keyed on depth and these say how it behaves per key. They feed no conclusion in this file.

Out-of-sample one-sided coverage by depth, across the same 1000 splits:

| depth | median | lower quartile | upper quartile | 5th percentile |
| ---: | ---: | ---: | ---: | ---: |
| 2 | 0.9475 | 0.9075 | 0.9762 | 0.8100 |
| 3 | 0.9487 | 0.8862 | 0.9712 | 0.7825 |
| 5 | 0.9450 | 0.8950 | 0.9800 | 0.7825 |
| 10 | 0.9475 | 0.9075 | 0.9812 | 0.8325 |
| 20 | 0.9425 | 0.9100 | 0.9762 | 0.8436 |

The calibrated margin `q(d)` itself, in ceiling units (percentage points of the ceiling), across the same splits:

| depth | median q(d) | lower quartile | upper quartile |
| ---: | ---: | ---: | ---: |
| 2 | 0.0536 | 0.0463 | 0.0770 |
| 3 | 0.0519 | 0.0332 | 0.0519 |
| 5 | 0.0436 | 0.0294 | 0.0519 |
| 10 | 0.0269 | 0.0203 | 0.0333 |
| 20 | 0.0161 | 0.0121 | 0.0230 |

## Source

- grid: `/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json`
- script: `results/a1_3_onesided_bound.py`
