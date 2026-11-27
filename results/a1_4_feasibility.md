# A1.4 — feasibility probes. The model as specified does not fit.

**Date:** 19 November 2026. **A1.4 was not run.** No coverage figure, no interval width, and no
model object were produced. This file records why, with measurements rather than argument.
Probe scripts: `results/a1_4_probes/`.

**What A1.4 specifies:** "Fit error ~ depth with a block-level random effect on both intercept
and residual variance (lme4 if frequentist, brms if you want the posterior predictive
directly)", then evaluate the posterior predictive interval for held-out blocks "under the same
10/10 split scheme as A1.3, 1,000 splits".

**Data:** the 8,000-row grid, `bias = ceiling_naive − ceiling_full`, mean 0.00015, SD 0.03074,
20 blocks. Depth entered as a 5-level factor so no functional form is imposed on it.

## Probe 1 — lme4 cannot express the model

`lme4` carries a single scalar residual SD. It has no way to give the residual variance a
block-level random effect. One of the two engines the prompt offers cannot fit the specified
model at all. This is a property of the package, not a result.

## Probe 2 — brms fits it but does not converge, and is far too slow

`brms` 2.23.0 on the rstan backend, `bf(bias ~ depth_f + (1|block), sigma ~ depth_f + (1|block))`,
2 chains, 1,000 iterations, 500 warmup, on 10 blocks:

| measurement | value |
| --- | --- |
| first fit including compilation | over 300 s |
| refit via `update()`, compilation reused | **265.1 s** |
| largest R-hat | **3.01** (chains have not mixed) |
| other diagnostics | low BFMI, bulk ESS too low, tail ESS too low |

At 265 s per refit, the specified 1,000 splits costs **about 74 hours**, before any increase in
iterations to address the R-hat.

## Probe 3 — glmmTMB is fast but fails on the same component

`glmmTMB` is not an engine the prompt names; it was tried only to locate the failure.

| specification | time | converged | standard errors |
| --- | ---: | --- | --- |
| full: `(1|block)` in mean and in sigma, raw scale | 1.4 s | **no** | NaN |
| full, response rescaled ×100 to percentage points | 1.2 s | **no** | NaN |
| random intercept only, sigma fixed across blocks | 0.1 s | yes | yes |
| random sigma only, mean fixed | 0.7 s | **no** | NaN |

Rescaling the response does not help, so the failure is not a numerical scaling artefact. The
component that fails is the **block-level random effect on the residual variance** — the exact
component that distinguishes A1.4 from a simpler model, and the one the activity exists to
test. The failed full fit reported a conditional intercept of 0.97 on a response whose SD is
0.031, and SD(block) of 1.034 and 0.999 for the two random effects, which are optimiser
artefacts and not estimates.

For reference, the specification that does converge gives a log-sigma model falling with depth
(intercept 1.412, then −0.085, −0.314, −0.682, −1.003 at depths 3, 5, 10, 20), consistent with
the known narrowing of dispersion with depth. It is recorded here as a diagnostic only. It is
not a result, because it has no block-level residual variance and so does not answer A1.4.

## Why this is not something to work around quietly

Dropping the block-level residual variance is the obvious way to make the model converge, and
A1.4's own forbidden list says: "Do not simplify the model to make it converge without logging
the change to OPEN_QUESTIONS.md first." It is logged as Q7 and nothing was simplified.

One untested possibility, noted and not acted on: the model omits span, so each block pools
four spans with different resolvability, which could produce the multimodality the R-hat
reports. Adding span is a change to the model form and therefore a decision.

## Probe 4 — the cause. Nine blocks have zero dispersion by construction.

Residual SD of `bias` within each (block, depth) cell, 80 rows per cell. Nine of the twenty
blocks sit at machine precision at every depth (SD about 1e-16, largest absolute bias about
1e-15): `comamonadaceae`, `cutibacterium`, `flavobacteriaceae`, `fusobacterium`,
`granulicatella`, `leuconostoc`, `nocardia`, `paenibacillus`, `porphyromonas`.

All nine have `ceiling_full` exactly 1.0 and `resolvable_full` = 1 at every span and depth.

**Mechanism.** A block whose target and neighbours share no haplotype has a ceiling of 1.0 at
full depth. Subsampling only removes sequences; it can never create a collision. So the naive
ceiling stays 1.0, the bias is identically zero, and the within-block residual variance is zero
by construction rather than by chance.

**Why that breaks the model.** The specified model gives log-sigma a block-level random effect
drawn from a normal distribution. These nine blocks require log-sigma near −37 while the other
eleven sit near −4. A normal random effect cannot cover a point mass at zero alongside a
continuous spread, so the posterior is bimodal and the likelihood surface is flat in that
direction. That is consistent with both failures observed: brms R-hat 3.01 with low BFMI, and
glmmTMB's non-positive-definite Hessian with NaN standard errors.

Across the eleven blocks where dispersion does exist, it is real and large: the between-block
SD of the cell SDs is 129% to 153% of the mean cell SD, against a sampling-noise floor of about
8% for n = 80. So there is genuine block-level dispersion to model — among the blocks that have
any.

**This is a property of the data, not of any software package.** No engine in any language can
fit a normal random effect to a distribution with a point mass at zero. Changing from R to
Python does not address it.
