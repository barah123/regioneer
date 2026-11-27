# Stage 1 findings

**Date:** 19 November 2026. **Inputs:** `STAGE1_RESULTS_TABLE.md` and the files it cites.

> **Written by the coding agent under explicit authorisation from the project lead** ("do all
> one at a time, you have my permission to write everything that has to be done"), departing
> from the activity plan's instruction that the project lead writes this document. Activity
> plan section I.5 lists it as the single highest-stakes document and requires independent
> critique before it is acted on. **That critique has not happened.** Treat every judgement
> below as a draft until it has.

---

## 1. What Stage 1 was asked to settle, and what it settled

| question | answer | confidence |
| --- | --- | --- |
| Which statistic does the abstention rule key on? | `min_depth` | moderate — one criterion of two, on 8 panels |
| Does a calibrated one-sided lower bound exist? | Yes | good on the median, poor at the tail |
| What is panel coverage at the declared tolerance? | 70.0% of grid panels, 66.7% of development panels | good, but on a screened frame |
| What are the honest coverage numbers on an unselected frame? | **not answered** | A1.5 is blocked on Stage 4 |

A fifth answer emerged that was not asked for and matters more than two of the four: the
uncertainty object is a mixture, not a single distribution. Section 5.

## 2. The abstention statistic is `min_depth`, provisionally

The two criteria disagree. In-sample AIC favours `mean_depth` by 768.6 units. Out-of-sample
performance on held-out panels favours `min_depth` — AUC 0.7735 against 0.6178, log-loss 0.4883
against 0.6123, better in 69.0% of 200 splits.

`min_depth` is selected because the rule is applied to panels the tool has never seen, so the
held-out criterion matches the deployment unit. A reading consistent with the split:
`mean_depth` correlates 0.580 with the thinned species' full depth and ranges from 6.25 to
142.75 across panels, so it carries panel identity, fits inside known panels and does not
transfer. That reading is consistent with the evidence; it has not been tested directly.

**The weakness to carry forward.** The modelling set holds 8 panels, not 20, because
conditioning on truth-not-resolvable drops the 12 panels with no non-resolvable span. Their
wrong-call rates run from 0.0018 to 0.5704 and two panels carry most of the errors. This is why
D29 defers the freeze to the end of Stage 6 rather than Stage 5.2.

Depth alone does not govern the error. With the minimum held fixed and the role held constant,
the wrong-call rate roughly doubles from one thinned neighbour to three at every depth —
0.1198, 0.1851, 0.2246 at depth 2. Whatever the rule keys on, it is not a function of the
panel minimum alone.

## 3. A calibrated lower bound exists, and its median flatters it

| | median | worst |
| --- | ---: | ---: |
| A1.3, depth-keyed one-sided bound, 1,000 splits | 0.9507 | 0.6803 |
| A1.4 route (c), one-sided lower, 20 LOBO folds | 0.9975 | 0.5725 |

K1 is satisfied on the median, which D27 fixes as the statistic. The statistical contribution
stands and the limit-result branch is not taken.

**The qualification is not separable from the claim.** A1.4's median is produced largely by
folds that cannot fail: ten of twenty cover at exactly 1.0000, nine of those being blocks whose
bias is identically zero. Its four worst folds are all blocks whose truth is not resolvable —
the cases the tool exists for. Any claim about the bound must state the worst fold beside the
median, which D27 now requires of every report.

Interval width is substantial: median 12.081 percentage points of the ceiling. A bound that
wide will abstain often, which is the intended behaviour but bears directly on how useful the
tool is in practice.

## 4. Panel coverage: the conversion factor is roughly 0.8, not the feared 0.35

Species-level coverage at depth 12 is 85.1% on 16S isolate groups. Panel-level coverage, which
is what the tool abstains on, is **70.0%** on the 20 grid panels and **66.7%** on the 30
species-rank development panels. The pre-Stage-1 expectation was that this could fall anywhere
between 30% and 86%; it landed near the top of that range, so panel members' depths are
strongly correlated rather than independent.

K2's trigger is panel coverage below 30% on an unselected frame. Both figures are far above 30%
— **but neither is on an unselected frame.** Both frames passed the same ≥10 target and ≥5
neighbour screen, by shared code, so neither can discharge K2. A1.5 is the activity that can,
and it is blocked.

The complete-genome tier is much thinner: 39.4% of species have ≥12 complete genomes against
85.1% on 16S isolate groups. D20 keeps copy-aware analysis alive pending A1.7.

## 5. The finding Stage 1 was not looking for: the population is a mixture

Of the 80 (block, span) pairs, **43 have zero dispersion** — not small, zero to machine
precision. Their members share no haplotype, so the ceiling is 1.0, subsampling can only remove
sequences and can never create a collision, and the bias is identically zero at every depth.
For these the ceiling estimate is exactly right and no interval is needed.

The other 37 have real, group-specific dispersion: a log-sigma random-effect SD of 0.8426
against a noise floor near 0.07.

A single model cannot span both, because a normal random effect cannot cover a point mass at
zero. That is why A1.4's specified model failed in brms and in glmmTMB, and why quadrupling the
groups from 20 to 80 made it worse rather than better.

**Consequence for the deliverable.** The uncertainty object is a mixture: certainty on
degenerate pairs, a calibrated interval on the rest. The tool should say "exactly resolvable,
no interval required" for the first kind and give a bound for the second, rather than applying
one interval to both. This is a design finding, not a failed activity.

## 6. Block target for Stage 6

Sizing follows `ESS = N·m/(1 + (m−1)ρ)`, with the cap `ESS ≤ N/ρ`. **All three parameters
declared**, since undeclared parameters are this project's recurring fault:

- **Target ESS = 100**, for a calibration slope, per D14. A flexible curve needs roughly double
  and is explicitly a stretch goal.
- **m = 6 to 8 assays per panel.** Implementation plan Stage 6 notes 6–8 rather than 4 buys
  back about a third of the block requirement at no cost.
- **ρ = 0.50 to 0.80**, measured here, not assumed. From A1.2's panel random-effect SDs on the
  logit scale, latent-variable ICC `τ²/(τ² + π²/3)`: 0.501 for the selected `min_depth` model,
  0.691 and 0.694 for the two-predictor models, 0.797 with k added.

| ρ | m = 6 | m = 8 | cap `ESS·ρ` |
| ---: | ---: | ---: | ---: |
| 0.50 | 59 | 57 | 50 |
| 0.60 | 67 | 65 | 60 |
| 0.80 | 84 | 83 | 80 |

**Recommended target: 85 blocks in `frame_full`**, which covers the worst measured ρ at m = 6
and clears the cap. At the optimistic end 60 would do, and the difference between 60 and 85 is
weeks of curation, so ρ is the parameter worth pinning down early in Stage 6.

**The caveat that matters.** ρ is estimated from 8 panels. It is the weakest input to the
largest cost in the project. The first 20 curated blocks should be used to re-estimate it
before the full target is committed.

Note also that for the ceiling-error outcome ρ is tiny — 0.008 to 0.059 depending on depth —
so the design effect is almost entirely a property of the resolvability endpoint, not of the
ceiling estimate.

## 7. What Stage 8 claims

Unchanged by Stage 1, and now better supported:

Published region recommendations do not transport across habitats. The mechanism is that
resolvability is collision-dominated and the neighbour set is habitat-determined. The
unmeasured train and test exact-sequence overlap in this class of evaluation explains why
individual studies looked conclusive. Resolvability cannot be certified below a measurable
reference depth.

Stage 1 adds two supporting claims that were not available before:

1. **Resolvability is near-binary at the (panel, assay) level.** 43 of 80 pairs are exactly
   resolvable with zero estimation error; the rest carry real, group-specific uncertainty.
   This is the mechanism behind the collision-dominated claim, stated structurally rather than
   as a correlation.
2. **A calibrated one-sided bound exists but its tail is poor.** Median coverage 0.95 and 1.00
   against worst-case 0.68 and 0.57, with the failures concentrated on non-resolvable panels.
   The honest claim is a bound that works on average and is least reliable exactly where it
   matters most.

Do not lead with the amplicon finding. It is published — doi 10.1093/ismeco/ycae034,
10.1038/s41598-023-30764-z, 10.1093/infdis/jiy508 — and appears here as a replication inside a
methodological contribution.

## 8. What Stage 1 did not settle

- **A1.5, honest coverage on an unselected frame.** Blocked on the Stage 4 habitat species
  lists. Until it runs, **K2 cannot be discharged**, and every coverage number in this document
  carries the `gLM-screened` frame label and may not be quoted as a general rate.
- **A1.7, the complete-genome refit.** Run on 19 November 2026, 21 days inside D20's date.
  The effective multiplier is 2.00×, so the equivalent threshold in that tier is 6.2 organisms
  and complete-genome coverage is 57.4% to 62.8% rather than 39.4%. Copy-aware analysis is
  retained (D33). What remains undone is a **direct** error refit on that tier, which needs
  resolvability outcomes on complete-genome panels and so belongs to Stage 3 and Stage 6.
- **ρ to better precision.** Estimated on 8 panels.
- **Whether `min_depth` survives more panels.** D29 makes the selection provisional for this
  reason.
