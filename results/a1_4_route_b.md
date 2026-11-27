# A1.4 route (b) — regrouping to the (block, span) pair

**Date:** 19 November 2026. **Engine:** glmmTMB. **Script:** `results/a1_4_route_b.R`.
**Rationale:** `resolvable_full` is fixed per (block, span), so the pair is the natural
grouping unit for a variance-of-variances. This quadruples the groups from 20 to 80.

## Result: more groups does not fix it, and the reason is now certain

| fit | groups | converged | standard errors |
| --- | ---: | --- | --- |
| all (block, span) groups | 80 | **no** | NaN |
| excluding zero-dispersion groups | 37 | **yes** | finite |

**43 of the 80 (block, span) groups have zero dispersion** — a larger share than the 9 of 20 at
block level, because splitting by span separates the fully-resolvable spans out of mixed
blocks. Quadrupling the groups therefore made the point mass at zero proportionally *worse*,
not better: 54% of groups against 45%.

This settles the diagnosis. The failure is not weak identification from too few groups. It is a
point mass at zero that a normal random effect on log-sigma cannot represent, and adding groups
cannot help because the added groups are mostly more zeros.

## The dispersion random effect is real and estimable, once the zeros are separated

On the 37 groups that have any dispersion, the model converges cleanly with finite standard
errors:

- SD of the group random effect on the mean: **1.4972** pp
- SD of the group random effect on log-sigma: **0.8426**

That second number is the quantity the whole of A1.4 was trying to estimate. It is large — the
noise floor for a log-SD estimated from 100 rows is about 0.07 — so block-specific dispersion
is a real feature of the data, not an artefact.

## What this means for A1.4's question

The population is a mixture of two kinds of (block, span) pair:

1. **Degenerate pairs (43 of 80).** The members share no haplotype, the ceiling is 1.0, and
   subsampling can never create a collision, so the bias is identically zero at every depth.
   The ceiling estimate is exactly right and no interval is needed.
2. **Non-degenerate pairs (37 of 80).** Dispersion exists, varies by group, and is estimable,
   with a log-sigma random-effect SD of 0.84.

A single model spanning both cannot be fitted, and does not need to be. The honest object is a
mixture: certainty on the degenerate pairs, and a calibrated interval on the rest.
