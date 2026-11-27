# Is the 0.065 floor a depth artefact or structural?

> **PARTIAL WITHDRAWAL, 24 November 2026.** The *mechanism* below — that the floor is carried
> by collisions with one or two carriers on their weaker side — was measured directly and
> stands. The **3/f quantification** in the section "What that does and does not imply" does
> **not**: tested independently in `results/target_threshold_checks.md`, the 3/f relation
> predicts a required depth of 421 against 72 observed, because it counts collisions where the
> verdict turns on collision *weight* against a ceiling cut of 0.99. Treat the 3/f arithmetic
> and any threshold derived from it as withdrawn pending a model that accounts for the cut.

**Date:** 24 November 2026. **Script:** `results/floor_check.py`.
**Method:** 75 genuinely colliding haplotypes across 20 blocks and 4 spans. Each block
subsampled to depth 20, 40 replicates, recording whether the collision remained visible —
that is, whether the subsample still contained the haplotype on **both** a target and a
neighbour isolate.

## Answer: structural in mechanism, and the discriminator is sharp

**40 of 75 colliding haplotypes (53.3%) are still missed at depth 20.** What separates them is
not the haplotype's overall frequency but **how many isolates carry it on its weaker side** —
a collision needs both sides present, so it survives only as long as the thinner side does.

| group | n | median carriers, weaker side | weaker side has 1–2 carriers |
| --- | ---: | ---: | ---: |
| missed at depth 20 | 40 | **1** | **80.0%** |
| recovered at depth 20 | 35 | 3 | 45.7% |

Read the other way round:

| weaker side carries | share of collisions missed |
| --- | ---: |
| 1–2 isolates | **66.7%** |
| 5 or more isolates | **6.2%** |

A tenfold difference in miss rate across a threshold of a few isolates. **The floor is carried
almost entirely by collisions riding on haplotypes with one or two carriers on one side.**

## What that does and does not imply

**It does not imply a hard floor independent of depth.** A haplotype carried by 1 of 24
isolates sits at about 4% frequency in that species; sampling 100 isolates would be expected to
find roughly four carriers, moving it out of the fragile class. Deeper reference does reduce
the miss rate.

**But it does not decline linearly with depth either.** The rate at which it falls is governed
by the rarity distribution of colliding haplotypes, which has a long tail. Roughly 3/f isolates
are needed to observe a haplotype of frequency f with reasonable confidence, so a collision at
4% frequency needs on the order of 70 isolates of the thinner species. Species that thin do not
reach that in current reference data.

**The consequence for Stage 6 is therefore conditional, and it is the answer that matters for
scoping.** Deeper ragged panels will improve calibration, so scoping Stage 6 around them is
sound. They will not reduce the floor to zero, and the achievable tolerance has a limit set by
how rare the colliding haplotypes are rather than by how much reference is collected. **That
limit should be stated rather than discovered**, and it is itself a reportable finding: the
error floor of this class of method is set by rare-side collisions, not by sampling effort.

## Threshold crossings, for the refusal rule

**Neighbour curve, per pair:** crosses the 10% tolerance at **depth 2.74**, between the grid's
depth-2 and depth-3 points.

That is the per-pair rate for thinning a single neighbour. A seven-member panel has seven
pairs, so the panel rate at that depth is higher. **Converting a per-pair threshold into a
per-panel one requires the aggregation, which is the part the floor leaves uncalibrated.** The
per-pair crossing is reportable; a per-panel neighbour threshold is not derivable from this
curve alone.

**Target curve:** does not reach 10% anywhere in the grid. Its lowest value is **0.1611 at
depth 20**, the deepest point available.

| depth | 2 | 3 | 5 | 10 | 20 |
| --- | ---: | ---: | ---: | ---: | ---: |
| target thinned | 0.4537 | 0.3889 | 0.3519 | 0.2519 | **0.1611** |

**The target threshold is not estimable from this grid.** Linear extrapolation on the last two
points would put the crossing near depth 27, but the curve is convex and flattening, so that is
a lower bound at best and is not offered as an estimate.
