# The five-habitat run under deposits_16s — V3–V4 only, 26 November 2026

**Unit of analysis:** one panel-assay row (265 of them, one per D53 panel). **Frame:** the same
265 D53 panels used in the complete-genome run. **Assay:** V3-V4_Herlemann2011. **Tier:**
`deposits_16s`, applicable in all five habitats under D61 (unlike `complete_genomes`, which D43
bars in adult_gut and oral). **Source:** `results/a3_1/run_five_habitats_deposits.R`, output
`results/a3_1/five_habitat_run_deposits.tsv`, integrity-checked by `check_run_integrity.py`.

This is the companion run to `results/a3_1/five_habitat_summary.md` (complete genomes), on a
separately extracted, separately verified reference source: standalone nuccore 16S deposits,
not genome-derived rRNA features. **This is the run that reaches adult_gut and oral**, the two
habitats D43 already measured as having the complete-genome tier unavailable.

## Integrity check

`check_run_integrity.py results/a3_1/five_habitat_run_deposits.tsv`: **n_attempted = 265,
n_errored = 0.** Every row resolved (131: abstain) or refused with a stated reason (134: 128
`panels_validate`, 6 `reference_store`). No unexplained `resolve()` failure.

## The result, by habitat

| habitat | panels | no reference | D65 conflict | resolvable | not_resolvable | insufficient_evidence |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| adult_gut | 76 | 22 | 3 | 11 | 2 | 38 |
| infant_gut | 17 | 0 | 0 | 12 | 1 | 4 |
| oral | 140 | 106 | 0 | 4 | 3 | 27 |
| skin | 28 | 0 | 3 | 5 | 8 | 12 |
| vaginal (provisional) | 4 | 0 | 0 | 0 | 0 | 4 |

**For the first time in this project, `not_resolvable` verdicts exist: 14 of them**, across four
habitats. Every prior run — the earlier complete-genome run, every fixture-level test — produced
only `resolvable` or `insufficient_evidence`. This run is evidence the pipeline can actually say
"no" on real data, not only "yes" or "I don't know."

`insufficient_evidence` splits by reason:

| habitat | `below_rule_depth` | `no_usable_product` |
| --- | ---: | ---: |
| adult_gut | 38 | 0 |
| infant_gut | 4 | 0 |
| oral | 23 | 4 |
| skin | 8 | 4 |
| vaginal | 4 | 0 |

oral's and skin's `no_usable_product` rows (4 each) are the same V3–V4 reverse-primer failure
measured in Q29 (*Cutibacterium*, *Arachnia*), now recurring in this tier's independent
reference source — the same biological fact, not a new defect.

## Independently re-verified before anything above was trusted

Two things were checked by hand, outside the engine, the same discipline used on the first run.

**`vaginal`'s uniform `below_rule_depth` refusal was checked against the store directly.**
Deposit-tier depth (distinct isolate groups) for the four panel species:

| species | depth |
| --- | ---: |
| *Lactobacillus crispatus* | 396 |
| *L. gasseri* | 479 |
| *L. jensenii* | 36 |
| *L. iners* | **3** |

**Every vaginal panel involves *L. iners*, at depth 3 — far below D61's deposits-tier gate of
13 — either as the target or as the thinnest neighbour.** That single species' thin
standalone-deposit record count is what drives all four panels to `insufficient_evidence`.
**This is the sharpest tier-non-transport result in the project so far**: under
`complete_genomes`, vaginal is D43's cleanest habitat, 4 of 4 resolvable, driven by *L. jensenii*
clearing depth 9. Under `deposits_16s`, the same four panels fail uniformly, driven by a
*different* species' thin depth in a *different* reference source. A habitat's verdict is not a
property of the habitat alone; it is a property of the habitat **crossed with** the reference
tier, and D13's depth-13 threshold was fitted specifically for this tier, not the one that made
vaginal look clean.

**One `not_resolvable` verdict was re-derived by hand**:
`skin::Staphylococcus_epidermidis` (target *S. epidermidis*, neighbours *S. aureus*, *capitis*,
*haemolyticus*, *hominis*). V3–V4 inserts extracted independently from
`deposits_store.tsv.gz`, primer-derived bases excised, exact-sequence overlap counted directly:

| | value |
| --- | ---: |
| distinct target (*S. epidermidis*) inserts | 237 |
| target inserts colliding with ≥1 neighbour | **9** |
| collisions vs *S. aureus* / *capitis* / *haemolyticus* / *hominis* | 5 / 3 / 5 / 2 |

Non-zero, real collisions, independently confirmed — the `not_resolvable` verdict is not an
artefact. The engine's reported ceiling (0.9892) and this hand count's implied ceiling
(1 − 9/237 ≈ 0.962) are not expected to match exactly, since the engine's ceiling is computed
over weighted observations and this check counts distinct sequences; the check is for the
qualitative fact of collision, which it confirms.

## The D65 conflict, same six panels

Identical to the complete-genome run — three adult_gut (*Adlercreutzia*), three skin
(*Micrococcus*/*Rothia*). D65's conflict is a property of the store's declared contract, not of
which tier is run.

## What this run does not show

It is one assay (V3–V4) on one tier (deposits). oral and adult_gut now have real verdicts for
the first time, which is what the week's deliverable needed — but neither habitat is uniformly
resolved: oral is mostly refused (129 of 140 panels: 106 no-reference, 23 depth, 4 no-product),
with only 4 resolvable and 3 not_resolvable among the 34 that reach a verdict at all. That oral
is the most-refused habitat even in the tier that was supposed to reach it is consistent with
D43's own measured ranking (oral's deposits coverage, 14.6%, was already the lowest of the five).
