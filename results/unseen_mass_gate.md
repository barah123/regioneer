# Gate test: the unseen-collision-mass estimator. It passes.

**Date:** 24 November 2026. **Script:** `results/unseen_mass.py`.

## 1. The mass framing reproduces the crossings — the 0.99 diagnosis is confirmed

Modelling the verdict as a **deficit against the 0.01 tolerance** rather than as a count of
hidden collisions reproduces the per-block crossings:

| block | observed crossing | mass model |
| --- | ---: | ---: |
| brucella_ochrobactrum | 5 | **5** |
| proteus_morganellaceae | 8 | 5 |
| streptomyces | 27 | **25** |
| rhizobium_agrobacterium | 115 | **120** |

Three of four within one grid step. This is the confirmation the counting models could not
give: they bracketed the observation at 10 and 194 because a count cannot express a weighted
threshold, and the weighted quantity recovers it.

## 2. The estimator rule, and the triviality check it has to survive

**Rule:** call a panel resolvable only when *observed deficit + estimated unseen deficit* <
0.01, with unseen mass estimated by Good-Turing (f₁/n) on the target's sampled haplotypes,
scaled by the target's half of the balanced weight and by the share of its haplotypes that
collide.

A1.4 route (c) taught that a rule can reach any error rate by refusing everything, so the
rule is measured on **both** axes, over 48 cells including the 35 whose truth is resolvable:

| depth | naive says resolvable | estimator says resolvable | naive wrong | estimator wrong |
| ---: | ---: | ---: | ---: | ---: |
| 5 | 83.8% | 22.3% | 11.2% | 3.8% |
| 10 | 80.6% | 15.2% | 8.5% | 1.8% |
| 20 | 77.8% | 11.5% | 5.8% | 0.5% |
| 50 | 73.7% | **66.2%** | 3.9% | **0.0%** |
| 100 | 74.4% | **71.0%** | 1.5% | **0.0%** |

**It is not trivial.** At depth 50 and above the estimator speaks on 66–71% of panels against
the naive rule's 74%, so it gives up roughly 7 points of coverage — and makes **no errors at
all** against the naive rule's 3.9% and 1.5%.

**It is too conservative at low depth.** At depth 20 it gives up 66 points of coverage to save
5.3 points of error, and the behaviour changes sharply between depth 20 and 50. That cliff is
a property of the Good-Turing estimate becoming unstable when few haplotypes have been seen,
and it is the part that needs work.

## 3. Why this dissolves the transport problem

Nothing has to transport. The estimate is computed **per panel from that panel's own
spectrum**, so *brucella* needing depth 5 and *rhizobium* needing 115 stops being a
contradiction to be averaged into 72 and becomes two panels with different spectra, each
correctly assessed. The 25-fold spread that defeated the fixed threshold is the thing this
rule reads rather than the thing it has to survive.

## 4. Reconciliation with the earlier null, stated before a reviewer finds it

An earlier result found **Good-Turing coverage did not predict individual block error,
R² = 0.006**, and this proposes a Good-Turing-family estimator. The two are not in conflict
and the family resemblance is close enough that silence would read as not having noticed.

| | earlier null | this estimator |
| --- | --- | --- |
| estimand | does a block-level **sequence-coverage statistic** predict that block's error | does the **unseen mass of colliding haplotypes** exceed a declared deficit tolerance |
| quantity | coverage over all haplotypes, collisions and non-collisions alike | collision mass only, weighted by its contribution to the ceiling |
| target | a continuous error rate | a threshold crossing at 0.01 |

The first being flat does not forbid the second being sharp: a statistic computed over every
haplotype is diluted by the overwhelming majority that do not collide, while the deficit is
carried entirely by the few that do. **Both results are reported together wherever either
appears.**

## 5. What is not established

**The estimator has not been applied to the habitat panels.** Doing so needs per-panel 16S
sequences for the habitat species, which is Stage 3 work and does not exist yet. The habitat
coverage figures in this project remain depth-threshold figures.

**Whether it resolves adult gut is therefore untested**, though the mechanism suggests it
would: adult gut's indeterminacy comes entirely from not knowing which fixed threshold to use,
and a panel-specific rule never needs one.

**The low-depth cliff is unresolved.** The rule is usable where panels are deep and overly
conservative where they are not, which is the opposite of the regime that most needs it.
