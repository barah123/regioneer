# FROZEN_RULES.md — the abstention rule

**Status: PROVISIONAL. Not yet frozen.**
**Drafted:** 23 November 2026, by the coding agent at the project lead's request.
**Freeze date: the exit of Stage 6, before any Stage 7 activity begins.** The date is set by
D29 and is deliberately later than the Stage 5.2 point the implementation plan originally
named.

---

## What this file is

The rule by which Regioneer refuses to answer. It is written down **before** any locked
evaluation exists, so that a disappointing result cannot be improved by adjusting the
threshold that produced it. Every value below is transcribed from a numbered decision in
`DECISIONS.md`. **No value here was chosen while writing this file.**

## Status of each clause

| clause | status | frozen at |
| --- | --- | --- |
| 1. Keying statistic | **provisional** | Stage 6 exit |
| 2. Threshold | settled by D13, re-expressed per tier by D33 | Stage 6 exit |
| 3. Verdict set | settled by D8 | Stage 6 exit |
| 4. Bound | settled by D27 and D28 | Stage 6 exit |
| 5. Reporting duties | settled by D5, D19, D27 | Stage 6 exit |

Clause 1 is the only one expected to change. D29 marks it provisional because it was selected
on 8 panels, which is too few to commit to, and it is revisited once Stage 6 curation has
produced more non-resolvable panels.

---

## 1. Keying statistic — PROVISIONAL

**The rule keys on `min_depth`: the number of distinct isolate groups held by the *thinnest*
member of the panel, the target included.**

*Source:* D29.

*Why the minimum and not the mean.* A thinly sampled neighbour hides exactly the haplotype
that would collide with the target, so a panel is only as reliable as its worst-sampled
member. The engine already records `min_depth` on every output row (Stage 2.3 rule 8).

*Why this is provisional.* The two selection criteria disagreed. Out-of-sample performance on
held-out panels favours `min_depth` — log-loss 0.4883 against 0.6123, AUC 0.7735 against
0.6178, better in 69.0% of 200 splits. In-sample AIC favours `mean_depth` by 768.6 units. The
held-out criterion was preferred because the rule is applied to panels the tool has never
seen, but the modelling set held only **8 panels**, with per-panel wrong-call rates from 0.0018
to 0.5704.

*What would change it.* Stage 6 curation adding non-resolvable panels, and the comparison
re-run on that larger set. A change requires a new numbered decision stating the evidence.

## 2. Threshold

**Error tolerance: the maximum acceptable rate of wrong `resolvable` verdicts is 10%.**

*Source:* D13, declared before panel coverage was computed and not revisable in response to a
coverage result.

Depth required to meet that tolerance, by reference tier:

| tier | required depth | source |
| --- | ---: | --- |
| 16S deposits, one sequence per organism | **12.4 organisms per species** | D13, from the five-depth error curve, R² = 0.98 |
| Complete genomes, full copy sets | **6.2 organisms per species** | D33, from the measured 2.00× multiplier |

**Both figures carry their frame.** The curve was fitted on the `gLM-screened` frame with one
16S sequence per organism. The complete-genome figure is an information-equivalence
measurement, not a direct error refit, because that tier has no resolvability outcome to
regress against. Neither may be quoted as a general rate (D19).

**Rounding is not settled here.** 12.4 and 6.2 both fall between integers, and the direction
of rounding changes the answer at the margin. The rounding convention is to be stated when
this file is frozen.

## 3. Verdict set

**Three verdicts, plus a tie-set, plus a flag. Never a rank.**

| verdict | meaning |
| --- | --- |
| `resolvable` | the panel's organisms can be told apart at this assay, at the declared tolerance |
| `not_resolvable` | they cannot; the assay's observed sequences collide |
| `insufficient_evidence` | the rule ran and refused: the reference data is below threshold |

A fourth state exists in the engine and is **not** a verdict: an **unassigned** verdict means
this rule has not been applied. It must never be reported as `insufficient_evidence`, because
"the rule refused" and "the rule has not run" are different facts.

**Tie-set:** the assays whose ceilings fall within **0.01** of the best observed ceiling
(D8). All members are reported together. A rank is never produced, because a low regret at a
low hit rate means the choice rarely matters, and a tie-set states that while a rank conceals
it.

## 4. Bound

**A calibrated one-sided 95% lower bound on the ceiling is claimed.**

*Source:* D28, which records K1 as satisfied on D27's reading.

| estimator | median out-of-sample coverage | worst fold or split |
| --- | ---: | ---: |
| A1.3, depth-keyed one-sided bound, 1,000 splits | 0.9507 | 0.6803 |
| A1.4 route (c), one-sided lower, 20 LOBO folds | 0.9975 | 0.5725 |

**The qualification is part of the claim, not a footnote.** A1.4's median is produced largely
by folds that cannot fail: ten of twenty cover at exactly 1.0000, nine of those being panels
whose bias is identically zero. Its four worst folds are all panels whose truth is not
resolvable — the cases the tool exists for. The bound works on average and is least reliable
exactly where it matters most.

**Which estimator ships is not settled here.** Both qualify. The choice between them, or a
decision to ship both, is to be made when this file is frozen.

## 5. Reporting duties attached to every verdict

1. **`min_depth` on every row**, including rows where the assay produced nothing usable
   (Stage 2.3 rule 8).
2. **The worst fold or split printed beside every coverage figure** (D27). No coverage number
   may appear alone.
3. **The frame named on every count** (D19). `gLM-screened` is an explicit frame name and a
   number carrying it may never be quoted as a general rate.
4. **B2's exact-match score printed adjacent to every headline accuracy** (D5), as the leakage
   diagnostic.
5. **Research thresholds labelled as such.** Target compatibility ≥ 0.95 and calibrated
   lower-confidence U ≥ 0.90 are proposed research values, not diagnostic standards, and every
   output says so.

## 6. The mixture, which the rule must not flatten

D30 records that the population is a mixture of two kinds of panel-assay pair:

- **Degenerate pairs.** The members share no haplotype, the ceiling is exactly 1.0, and
  subsampling cannot create a collision. 43 of 80 pairs in the Stage 1 data. For these the
  estimate is exactly right and **no interval is needed**.
- **Non-degenerate pairs.** 37 of 80. Real, group-specific uncertainty, with a log-sigma
  random-effect SD of 0.8426.

A single interval applied to both would be wrong in both directions: too wide for the first,
and estimated from a population half of which cannot vary. **How the rule distinguishes the
two cases is not settled here** and is to be decided before the freeze.

---

## Open before the freeze

Four items, each to be resolved by a numbered decision:

1. Whether `min_depth` survives the comparison re-run on Stage 6's curated panels (clause 1).
2. The rounding convention for 12.4 and 6.2 (clause 2).
3. Which bound estimator ships, or both (clause 4).
4. How the rule handles the degenerate and non-degenerate strata differently (clause 6).

## After the freeze

Add to `CLAUDE.md`: *FROZEN_RULES.md is frozen as of \<date\>. Any change requires a new
numbered decision.* Nothing in Stage 7 may alter this file.
