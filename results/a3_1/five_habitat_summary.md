# The five-habitat run — V3–V4 only, 25 November 2026

**Unit of analysis:** one panel-assay row (265 of them, one per D53 panel). **Frame:** the 265
D53 panels (76/17/140/28/4, adult_gut/infant_gut/oral/skin/vaginal), reconstructed from
`results/a3_2/family_bound_summary.json` and checked to match it exactly before use. **Assay:**
the single verified assay, V3-V4_Herlemann2011 (`CCTACGGGNGGCWGCAG` / `GACTACHVGGGTATCTAATCC`).
**Tier:** `complete_genomes`, the only one A3.1 built. **Source:** `results/a3_1/run_five_habitats.R`,
output `results/a3_1/five_habitat_run.tsv`, integrity-checked by
`results/a3_1/check_run_integrity.py`.

This is the project's first execution of the full pipeline — panel reconstruction, reference
store, `resolve()`, `abstain()`, provenance — on real extracted sequences rather than fixtures.

## Integrity check, run before anything below was trusted

`check_run_integrity.py` read the output file independently of the generating script's own print
statements. **n_attempted = 265, n_errored = 0.** Every row is either resolved (`resolve_only` or
`abstain`, 101 rows) or refused with a stated reason (`panels_validate` or `reference_store`,
164 rows). No row carries an unexplained `resolve()` try-error. This is the guard the project
lead asked for, applied to this run's actual output rather than assumed from a clean-looking
printout — the first run of this script produced one of those and it was wrong.

## The result, by habitat

| habitat | panels | no reference | D65 conflict | no verdict (tier N/A) | resolvable | not_resolvable | insufficient_evidence |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| adult_gut | 76 | 39 | 3 | 34 | 0 | 0 | 0 |
| infant_gut | 17 | 4 | 0 | 0 | **13** | 0 | 0 |
| oral | 140 | 115 | 0 | 25 | 0 | 0 | 0 |
| skin | 28 | **0** | 3 | 0 | **6** | 0 | **19** |
| vaginal (provisional) | 4 | 0 | 0 | 0 | **4** | 0 | 0 |

**Correction, 26 November 2026.** The skin row originally reported here read `no reference = 3`.
That was wrong — a transcription error made assembling this table by hand, not a defect in the
run or its data. The true figure, verified directly against `five_habitat_run.tsv` with a
cross-tab rather than hand-counting (`stage × verdict × reason_class`, 28 skin rows, 0 duplicate
`panel_id`s), is **0**: `reference_store=3, abstain/resolvable=6,
abstain/insufficient_evidence(below_rule_depth)=15, abstain/insufficient_evidence(no_usable_product)=4`,
summing to 28 exactly. The "3" belonged only in the D65-conflict column; I had copied it into
the wrong one as well.

**The categories are mutually exclusive by construction, and the construction is a fixed
precedence, not a guarantee that only one reason ever applies.** `run_five_habitats.R` checks
each panel in this order: (1) does it contain both labels of a D65 shared-taxon pair — refused
as `reference_store` if so; (2) does any member lack a reference sequence — refused as
`panels_validate`; (3) does `resolve()` itself fail; (4) is the tier applicable in this habitat;
(5) the depth gate and deficit comparison inside `abstain()`. A panel is reported under the
**first** check it fails, so a panel reported as a D65 conflict was never tested against the
later checks, and the table cannot by itself say whether a different failure sits underneath.

**That question was asked and answered directly, since it bears on what the conflict is
actually costing.** Depth was computed from the store for all 6 D65-conflict panels, bypassing
`resolve()` entirely so the store's uniqueness constraint does not get in the way:

| panel | target depth | min neighbour depth | clears D61's gate (≥7 both) |
| --- | ---: | ---: | --- |
| adult_gut::Adlercreutzia_caecimuris | 0 | 3 | no |
| adult_gut::Adlercreutzia_equolifaciens | 3 | 0 | no |
| adult_gut::Adlercreutzia_equolifaciens_1 | 3 | 0 | no |
| skin::Micrococcus_aloeverae | 41 | 9 | **yes** |
| skin::Micrococcus_luteus | 41 | 9 | **yes** |
| skin::Rothia_mucilaginosa | 9 | 9 | **yes** |

**The answer is asymmetric between the two habitats.** adult_gut's three would have failed the
depth gate regardless of the D65 conflict — moot in any case, since D43 bars a verdict there on
tier-applicability grounds alone. **skin's three clear the gate comfortably and skin's tier is
applicable.** For these three panels, the D65 conflict is not standing in front of a depth
problem; it is the *only* reason no verdict exists. Resolving Q28 would not merely tidy a
bookkeeping category for skin — it would produce three additional real verdicts in the one
habitat among these six where a verdict was otherwise available.

**adult_gut and oral carry no verdicts anywhere in this table, by design, not by failure.** D43
marks the `complete_genomes` tier `applicable = no` in both, and A3.1 built only that tier. Every
one of their runnable panels reached `resolve()`, got a ceiling, and was then correctly refused a
verdict by `abstain()` because the tier does not apply — recorded per panel as "no verdict: D43
marks the complete_genomes tier applicable = no", never as a silent drop. Verdicts for these two
habitats need the deposits-16S tier, which A3.1 did not extract.

**No `not_resolvable` verdict appears anywhere in this run.** That is a property of this
particular assay and these particular panels at this reference depth, not a property of the
method; it is reported rather than interpreted.

## The 17 resolvable verdicts, independently re-verified

All 17 (13 infant_gut, 4 vaginal) carry `ceiling = 1.0000` exactly. Given that two defects were
found earlier the same day in the exact code path that builds the observations these ceilings
are computed from, two of the 17 were re-derived **by hand, outside the engine**, directly from
`results/a3_1/reference_store.tsv.gz`: IUPAC-aware primer matching reproduced independently,
V3–V4 inserts extracted with primer-derived bases excised (Stage 2.3 rule 2), and cross-species
exact-sequence overlap counted directly.

| panel | target | distinct target inserts | cross-species collisions found independently | engine's ceiling |
| --- | --- | ---: | ---: | --- |
| infant_gut::Bifidobacterium_longum | *B. longum* | 20 | **0**, against all 4 neighbours | 1.0000 |
| vaginal::Lactobacillus_jensenii | *L. jensenii* | 2 | **0**, against all 3 neighbours | 1.0000 |

Both agree with the engine exactly. **This is not a claim that every ceiling=1 row is correct** —
only these two were checked — but it is evidence against a systematic artefact: the full
distribution of computed ceilings (95 rows across all habitats) is not uniformly 1. 80 of 95
(84%) are exactly 1; the other 15 range from 0.75 to 0.99976, so the engine is computing real,
varying values and these two independently-verified cases are not the only kind of answer it
gives.

## skin's 19 `insufficient_evidence`, split by reason

| reason_class | n | what it means |
| --- | ---: | --- |
| `below_rule_depth` | 15 | the panel's thinnest member (often the target) has fewer than 7 complete genomes, the complete-genome tier's depth gate under D61 |
| `no_usable_product` | 4 | *Cutibacterium acnes, granulosum, namnetense, modestum* — the V3–V4 reverse primer fails on every sequence of these species, measured and written up as Q29 |

Two more panels carrying the same Q29 defect — oral's *Arachnia propionica* and *Cutibacterium
acnes* — never reach `abstain()` at all, because oral's tier is inapplicable; they show
`n_amplified = 0` at the `resolve_only` stage instead.

## The 6 D65-conflict refusals

Exactly the count Q28 measured. `adult_gut::Adlercreutzia_equolifaciens`,
`..._equolifaciens_1`, `..._caecimuris`; `skin::Micrococcus_luteus`, `..._mucilaginosa`
(Rothia), `..._aloeverae`. Refused at the reference-store boundary before `resolve()` runs,
per Q28's unresolved conflict between D65 and the store's declared uniqueness key. Not a run
failure; not worked around.

## What this run does not show

It is one assay (V3–V4) on one tier (complete genomes), and it does not demonstrate anything
about assay choice varying across panels — that demonstration already exists from Stage 1 and
the contradicting literature, per the project lead's own framing, and was explicitly not this
run's job. Adult_gut and oral have no verdict in this tier at all; a verdict for those two
habitats needs the deposits-16S tier, not a different assay.
