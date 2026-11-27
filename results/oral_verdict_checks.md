# The oral verdict — three checks before it is written down

**Date:** 24 November 2026. **The oral K2 verdict is NOT settled and was not written into
`DECISIONS.md`.** These checks were run first because that file is append-only.

## 0. A correction to the record, with evidence

It was proposed that panel **construction** (D38), not panel **size** (D37), moved adult gut
from 27.0% to 40.5%. That is not what happened. Both figures are congener panels, differing
only by the cap:

| construction | uncapped | k = 7 |
| --- | ---: | ---: |
| whole habitat (D34 as written) | 0.0% | 45.1% |
| congeners (D38) | **27.0%** | **40.5%** |

27.0% and 40.5% sit in the same row. **D37, the panel size, produced the change.** D38 matters
enormously in its own right — it takes the uncapped figure from 0.0% to 27.0% — but it is not
what moved adult gut across the threshold.

## 1. Which tier is 14.6% computed on?

**The A+B deposit tier.** D20 and D33 correct the *complete-genome* threshold from 12.4 to 6.2,
so that correction does not touch the 14.6% figure.

Applying it where it does belong, at tier A:

| habitat | tier A ≥12 | tier A ≥6 (D33) | tier A+B ≥12 |
| --- | ---: | ---: | ---: |
| adult gut | 6.8% | **28.4%** | 40.5% |
| infant gut | 58.8% | **76.5%** | 76.5% |
| oral | 0.0% | **0.0%** | 14.6% |
| skin | 25.0% | **32.1%** | 57.1% |
| vaginal | 0.0% | **100.0%** | 100.0% |

The D33 correction is large elsewhere — vaginal moves from 0.0% to 100.0% — and **does
nothing for oral, which is at zero under both thresholds.** Oral's complete-genome coverage is
not marginal; it is absent.

## 2. Did the build use a generic database? Yes, and it matters.

**The suspicion is confirmed in mechanism.**

| habitat | species | zero NCBI records | HMT / oral-taxon / sp. names |
| --- | ---: | ---: | ---: |
| oral | 158 | **23 (14.6%)** | **35 (22.2%)** |
| adult gut | 113 | 14 (12.4%) | 7 (6.2%) |
| infant gut | 35 | 0 | 0 |
| skin | 37 | 0 | 0 |
| vaginal | 6 | 0 | 0 |

**22 of the 23 oral species returning zero records (96%) carry the special naming** —
*Leptotrichia* sp. oral taxon 215, *Actinomyces* sp. HMSC035G02, *Bacteroidetes* oral taxon
274, *Alloprevotella* sp. oral taxon 473. These are the taxa the expanded Human Oral
Microbiome Database exists to resolve, and a generic NCBI query by name cannot find them.

**Size of the artefact.** Excluding unqueryable names entirely:

| habitat | all names | queryable only | shift |
| --- | ---: | ---: | ---: |
| oral | 14.6% | **24.0%** | **+9.4 points** |
| adult gut | 40.5% | 43.5% | +2.9 points |

**This is a lower bound on what an eHOMD-based build would recover**, because eHOMD would also
add genomes for species that currently return few records, not only for those returning none.
24.0% remains below 30%, so the verdict does not flip on this evidence alone — but it moves
the result two thirds of the way to the threshold, from a source artefact.

**Conclusion: the oral verdict is not publishable as it stands.** It must be recomputed with
eHOMD as the reference source for that habitat before K2 is applied there.

**A pipeline defect found alongside.** One entry in the oral species list is
`genus:Streptococcus`, a genus-level call that leaked into a species table. The species list
needs a rank filter.

## 3. Matched panel size — uninformative, reported as such

Restricting to panels with exactly 3 congener neighbours:

| habitat | panels | coverage |
| --- | ---: | ---: |
| oral | 12 | 33.3% |
| adult gut | 12 | 0.0% |
| infant gut | 4 | 0.0% |
| skin | 4 | 0.0% |
| vaginal | 4 | 100.0% |

**Between 4 and 12 panels per cell. These numbers carry no weight**, and oral scoring above
adult gut here should not be read as a result. The decomposition the matching was meant to
achieve — separating "oral has more confusers" from "oral has less data per confuser" — is not
answerable at these sample sizes.

What can be said descriptively, from the full data rather than the matched subset: oral has
the most congeners per target (median 5, against 0 to 3 elsewhere) **and** the thinnest
references (median 10 records per species, the lowest of the five). Both mechanisms are
present. Their relative contribution is not established.
