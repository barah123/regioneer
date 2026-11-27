# Three checks on the depth-72 target threshold. Two fail. Do not adopt 72.

**Date:** 24 November 2026. **Conclusion: 72 should not be written into the rule, and the
reason is not caution — it is that the number does not survive either corroboration.**

## Check 1 — frequency-spectrum corroboration: fails

The 3/f relation predicts that a crossing at depth 72 means roughly 10% of collisions sit
below 4.2% frequency. Measured directly on the colliding haplotypes:

| frequency below | share of collisions |
| --- | ---: |
| 2.0% | 49.3% |
| **4.2%** | **68.0%** |
| 10.0% | 85.3% |

**68%, not 10%.** Inverting, the frequency whose exceedance mass is 10% is 0.7%, implying a
depth of 421.

I then corrected the frequency definition — the extension thins only the **target**, so the
binding quantity is target-side carrier frequency, not the minimum across species. That did
not reconcile it either. Two aggregations are available and they **bracket** the observed
crossing rather than predicting it:

| model | implied crossing | against observed 72 |
| --- | ---: | --- |
| a panel errs if **any** collision is hidden | 194 | over-predicts required depth |
| a panel errs only if **all** collisions are hidden | 10 | under-predicts |
| **observed in the grid** | **72** | — |

**The reason both fail is the ceiling cut.** A panel is called resolvable at ceiling ≥ 0.99,
so the question is not whether a collision is hidden but whether enough collision **weight**
is hidden to cross 0.99. A collision at 2% frequency contributes about 1% of ceiling deficit,
right at the threshold, so small collisions can remain visible without changing the verdict.
Neither counting model captures that.

**This undermines a claim I made earlier.** `results/floor_structural.md` states that the
error floor at depth n is the mass of collisions below frequency 3/n. That statement inherits
the same model and is not supported by this check. The floor's *mechanism* — rare-side
collisions — stands, since it was measured directly. The **3/f quantification does not** and
should be treated as withdrawn pending a model that accounts for the ceiling cut.

## Check 2 — transport: fails, and this is the decisive one

Per-cell crossings within the fixed cohort, computed separately:

| block | crossing depth | median target-side collision frequency |
| --- | ---: | ---: |
| brucella_ochrobactrum | 5, 5, 5, 5 | 0.386 |
| proteus_morganellaceae | 5, 5, 15 | 0.902 |
| streptomyces | 25, 25, 30 | 0.015 |
| rhizobium_agrobacterium | 105, 115, 125 | 0.008 |

**Range 5 to 125. Median 15. The pooled figure of 72 is the average of a 25-fold spread, and
it sits nowhere near the median.**

The spread is **not** explained by sampling depth: correlation between target sampling depth
and required depth is **r = −0.19**, essentially nothing. It is explained by collision
frequency — *brucella* and *proteus* carry collisions at 39% and 90% frequency and need depth
5, while *rhizobium* carries them at 0.8% and needs 125.

**So the determinant is a property of the taxa, not of sampling effort**, and a single target
threshold cannot be correct for all panels. The hypothesis that better-sampled species would
need more depth is also refuted: the correlation runs weakly the other way.

## Check 3 — the adult gut sweep: indeterminate

Coverage as a continuous function of the target threshold, neighbour field held at 13:

| T | adult gut | infant gut | oral | skin | vaginal |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 13 | 40.5% | 76.5% | 14.5% | 57.1% | 100.0% |
| 20 | 32.4% | 76.5% | 13.8% | 57.1% | 100.0% |
| **24** | **≈30%** | 76.5% | — | — | — |
| 30 | 27.0% | 76.5% | 11.6% | 53.6% | 100.0% |
| 50 | 21.6% | 76.5% | 8.0% | 50.0% | 50.0% |
| 72 | 20.3% | 70.6% | 5.1% | 39.3% | 50.0% |
| 125 | 17.6% | 64.7% | 4.3% | 39.3% | 50.0% |

**Where each habitat crosses the 30% bar:**

| habitat | crosses at | verdict |
| --- | --- | --- |
| oral | already below at T = 13 | **refuse, robustly** |
| infant gut | never within 13–200 | **service, robustly** |
| skin | never within 13–200 | **service, robustly** |
| vaginal | never within 13–200 | **service, robustly** |
| **adult gut** | **T = 24** | **indeterminate** |

**Adult gut's crossing at T = 24 sits inside the measured range of required depths (5–125) and
close to its median (15).** By the test specified — does the crossing sit well inside the
plausible range for the true threshold — adult gut is genuinely indeterminate and should be
reported as such rather than assigned by a parameter choice.

## What this settles

**Three verdicts are robust to the target threshold across its entire plausible range.** Oral
refuses at every value; infant gut, skin and vaginal serve at every value. Those three do not
depend on this parameter at all, which is a stronger position than they held an hour ago.

**One verdict is indeterminate** and must be reported that way.

**72 is not adopted.** It is the mean of a distribution spanning 5 to 125 whose median is 15,
it failed the independent corroboration, and the spread is driven by a property of the taxa
that a fixed threshold cannot express.

## The asymmetry still stands

None of this touches the finding that motivated the two-field structure. Thinning the target
is far more damaging than thinning a neighbour, measured at both ends: a 4× ratio of rates at
fixed depth, and a large ratio of required depths. **The structure is confirmed; only its
parameter is not.**
