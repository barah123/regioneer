# Four checks: reference bias, the corrected threshold, the vaginal jump, the rank filter

**Date:** 24 November 2026.

## 1. Reference bias — confirmed, and larger than expected

**How the capped whole-habitat panels were selected:** the species list is sorted by
prevalence descending and the first k taken, so they are **the k most prevalent species in the
habitat**. The proposed explanation is therefore testable, and it holds.

Median reference depth, deposit tier:

| habitat | 7 most prevalent | congeners | ratio |
| --- | ---: | ---: | ---: |
| skin | 554 | 29 | **19×** |
| oral | 78 | 10 | **7.8×** |
| infant gut | 735 | 203 | 3.6× |
| adult gut | 44 | 18 | 2.4× |
| vaginal | 81 | 258 | 0.3× |

**The claim is made on four habitats, not five: prevalent habitat generalists are better
sequenced than the target's own congeners by between 2.4-fold and 19-fold.** Vaginal is
excluded from the claim for the reason given below, and the four-habitat result is strong
without it.

**The organisms you most need to distinguish your target from are systematically the least
sequenced.** Adopting the scientifically correct panel construction therefore buys worse
measured coverage, which is why whole-habitat panels score 45.1% at k = 7 against congeners'
40.5%. The better-looking number comes from comparing the target against organisms it was
never at risk of being confused with.

**Vaginal is the exception and is uninformative.** It holds only 6 species, so the "7 most
prevalent" set is the whole habitat, and its congeners are the four *Lactobacillus* species
which are also its most-deposited. The contrast cannot be drawn at that size.

This is a reference-bias result in its own right and does not depend on anything else in the
project being true.

## 2. The corrected threshold: 6.2 organisms, measured

**The value is 6.2**, from D13's 12.4 divided by the 2.00× multiplier.

**The multiplier was measured, not assumed**, which is what D20 required. A1.7 compared two
haplotype-discovery curves on the same organisms: the one-sequence-per-organism regime reaches
0.4054 discovery at 12 organisms, and the full-copy-set regime reaches it at 6. Derivation in
`results/a1_7_findings.md`, logged in `STAGE_LOG.md` on 19 November. Its stated limit travels
with it: it is an information-equivalence measurement, not a direct error refit, because the
complete-genome tier carries no resolvability outcome to regress against.

**But the rounding of 6.2 is undeclared, and it moves a number materially:**

| habitat | tier A ≥6 | tier A ≥7 | difference |
| --- | ---: | ---: | ---: |
| adult gut | **28.4%** | **10.8%** | 17.6 points |
| skin | 32.1% | 32.1% | 0 |
| infant gut | 76.5% | 76.5% | 0 |
| oral | 0.0% | 0.0% | 0 |
| vaginal | 100.0% | 100.0% | 0 |

**Declared in D41 (24 November): ceiling, so ≥7 at this tier and ≥13 at the deposit tier.**
Adult gut's complete-genome figure is therefore **10.8%**, not 28.4%. The deposit-tier K2 table
was recomputed at ≥13 and is unchanged in every habitat, because no panel minimum falls at
exactly 12, so no K2 verdict moves.

## 3. The vaginal 0% → 100% jump rests on one species

Complete-genome depths: *L. crispatus* 47, *L. iners* 30, *L. gasseri* 28, *G. vaginalis* 25,
*U. parvum* 10, *L. jensenii* **9**.

Panels are *Lactobacillus* only, four species, so **every panel contains *L. jensenii* at
depth 9**. Nine clears a threshold of 6 and fails one of 12. That is the entire jump.

Not an off-by-one — the arithmetic is correct. But it is a result resting on **one species'
depth in a four-panel habitat**.

**This dependency travels with the number wherever it is reported.** Vaginal's complete-genome
coverage is not an estimate with uncertainty around it; it is a single binary outcome
determined by whether *L. jensenii*'s nine genomes clear the declared threshold. Under D41's
ceiling convention at ≥7 it clears, and the figure is 100%. A reader who discovers this
unaided will discount everything around it, so it is stated wherever the figure appears.

## 4. The rank-filter defect is not oral-only

| habitat | non-species entries | examples |
| --- | ---: | --- |
| adult gut | **10** | `Firmicutes bacterium CAG:83`, `Oscillibacter sp. CAG:241`, `Eubacterium sp. CAG:38` |
| oral | 1 | `genus:Streptococcus` |
| infant gut, skin, vaginal | 0 | — |

Two different defects. Oral's is a genus-level call leaking into a species table. Adult gut's
are **CAG entries — metagenome-assembled co-abundance bins**, which are not named species and
cannot be queried by name either.

**Un-nameable entries account for 86% of adult gut's zero-record species and 100% of oral's.**

Coverage at k = 7 with un-nameable entries excluded:

| habitat | as built | nameable only | shift | K2 at 30% |
| --- | ---: | ---: | ---: | --- |
| adult gut | 40.5% | 46.2% | +5.6 | service either way |
| oral | 14.6% | 24.0% | +9.4 | **fires either way** |
| infant gut | 76.5% | 76.5% | 0 | service |
| skin | 57.1% | 57.1% | 0 | service |
| vaginal | 100.0% | 100.0% | 0 | service |

**Only oral's verdict is in question.** The other four are unchanged by the artefact. And
24.0% does not clear 30%, so the oral rebuild on a habitat-specific reference source will
decide that verdict rather than confirm it.

## 5. K1 rests on A1.3 alone

A1.4 route (c) measured coverage of a predictive interval on the estimation bias. For the nine
zero-dispersion blocks the bias is identically zero, so any interval containing zero covers
trivially. **Its 0.9975 is therefore not independent evidence and should not be cited beside
A1.3's figure as a second line of support.** D28 currently tabulates both without that
distinction.

A1.3 carries K1 on its own, and carries it better than "passes 0.93" conveys: median
out-of-sample one-sided coverage **0.9507 against a nominal 0.95** is essentially exact
calibration.

**Scope consequence.** Regioneer ships a calibrated one-sided lower bound, not a point
estimate with a depth-keyed refusal. An earlier agent recommendation to lead with the coverage
limit as the headline finding is **withdrawn**: the statistical contribution survives, and the
deliverable is a calibrated instrument with a refusal rule. Coverage remains a reported limit
on where that instrument can be applied.
