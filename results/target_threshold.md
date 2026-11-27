# The target threshold is derivable now, and it changes a verdict

**Date:** 24 November 2026. **Scripts:** `results/extend_target_grid.py` and the fixed-cohort
re-run. **This supersedes the statement that the target threshold must wait for Stage 6.**

## The depth reconciliation — my figure was the wrong quantity

I justified stopping the grid at depth 20 by saying blocks had a median depth of 24. **That was
the per-panel *minimum* from A1.1, not the per-species depth.** Measured directly on the grid's
own blocks:

| | median | Q1 | Q3 | max |
| --- | ---: | ---: | ---: | ---: |
| all species (n = 86) | **76** | 25 | 119 | 223 |
| target species (n = 20) | **106** | 38 | 124 | 183 |

Both figures were correct and they measure different things. The grid can be extended: all 20
targets support depth 20, 15 support 30, 14 support 50, and 13 support 70.

## The extended target curve

First pass, all available cells, was non-monotonic at depth 50 — a composition change, since
the blocks contributing drop from 1,080 evaluations at depth 20 to 520 at depth 100. Re-run on
a **fixed cohort**: the 13 (block, span) cells whose target has at least 100 isolates and whose
truth is not resolvable, across 4 blocks — *brucella_ochrobactrum*, *proteus_morganellaceae*,
*rhizobium_agrobacterium*, *streptomyces*. 520 evaluations at every depth.

| depth | 2 | 3 | 5 | 10 | 20 | 30 | 40 | 50 | **70** | **100** |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| wrong-call rate | 0.4981 | 0.4596 | 0.3769 | 0.3058 | 0.2423 | 0.1808 | 0.1635 | 0.1500 | **0.1038** | **0.0442** |

Monotonic throughout. **The curve crosses the 10% tolerance at depth 72.**

## The asymmetry, properly quantified

| thinned member | depth at which panel risk reaches 10% |
| --- | ---: |
| a single neighbour | **≈ 3** |
| the target | **≈ 72** |

**The target needs roughly 24 times the depth of a single neighbour for the same panel-level
risk.** The 4× figure measured earlier was the ratio of rates at a fixed depth of 2; this is
the ratio of the depths required, which is the quantity a threshold needs and is far larger.

## What it does to the verdicts

| habitat | current rule T=13 N=13 | derived rule T=72 N=3 | change |
| --- | ---: | ---: | --- |
| vaginal | 100.0% | 50.0% | service → service |
| infant gut | 76.5% | 70.6% | service → service |
| skin | 57.1% | 46.4% | service → service |
| **adult gut** | **40.5%** | **21.6%** | **service → REFUSE** |
| oral | 14.5% | 6.5% | refuse → refuse |

**Adult gut flips from service to refusal.** Oral's verdict is unchanged but its number falls
further. The derived rule is substantially more conservative than the current one.

## Three reasons this is not yet a decision

1. **The cohort is 4 blocks and 13 cells.** The curve is clean and monotonic on it, but it is
   not a broad base, and the blocks that support depth 100 are by construction the
   best-sampled ones. Whether the threshold transports to typical panels is untested.
2. **The neighbour value of 3 is per-pair, not per-panel.** A seven-member panel has seven
   chances to hide a collision, so applying a per-pair threshold to each member in turn is too
   permissive. The conversion needs the aggregation that the floor leaves uncalibrated.
3. **It changes a verdict.** Adult gut moving to refusal is a substantive change to what the
   tool claims, and it should not follow from an agent's parameter choice.

## What this does settle

The instruction to pin the target field and mark it for Stage 6 rested on the threshold being
underivable. **It is derivable.** The structure of the rule — two fields, target set higher —
is confirmed by measurement rather than assumed, and the ratio is 24× rather than the 4× that
motivated it.
