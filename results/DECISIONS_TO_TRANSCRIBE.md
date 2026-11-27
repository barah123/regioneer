# Decision text for transcription into `DECISIONS.md`

**Approved by the project lead 25 November 2026**, all ten recommendations in
`results/RECOMMENDATIONS.md`, with four refinements folded in. `DECISIONS.md` is not
agent-editable, so this is the finished text for you to paste. Nothing here has been written
into `DECISIONS.md`.

`DECISIONS.md` ends at **D52**. These are **D53 to D67**, in dependency order, plus one
amendment to D21 and one correction to D44.

**This file supersedes the three earlier drafts**, which should be ignored now:
`results/a3_2/decisions_draft_q18_q20.md`, `results/decisions_draft_memo_batch.md`,
`results/decisions_draft_d31_replacement.md`. Mapping from their numbering:

| here | earlier draft | question |
| --- | --- | --- |
| D53, D54, D55 | same | Q18, Q19, Q20 |
| D56 | D56 | adult gut |
| D57 | D57 | estimator to Tier 2 |
| D58 | D61 | descent triggers |
| D59 | *new* | Q24 |
| D60 | D58 | Q15 |
| D61 | D59 | Q16 |
| D62 | D62 | Q14 |
| D63 | *new* | Q21 |
| D64 | *new* | Q23 |
| D65 | D63, **replaced** | Q22 |
| D66 | D64 | zero vs missing |
| D67 | D60 | Q17 |

The dropped D63 merge rule is not reproduced anywhere. It was wrong: prevalence is a share of
samples and does not add.

---

## D53 — The family bound on D46's union, 25 November 2026 (resolves Q18)

D46 says an organism is a congener of the target if it is one under either the current or the
prior circumscription. Read systematically that wording makes *Escherichia coli* a congener of
*Cutibacterium acnes* through the wastebasket basonym *Bacterium*. The bound:

> **A prior genus counts toward D46's union only when the prior genus and the current genus sit
> in the same family under the declared taxonomy of D44.**

*Rationale.* A genus split within a family is a phylogenetic refinement among organisms that
remain close relatives, which is exactly the case where removing the organism from the panel
loses a true confuser. A reassignment that crosses families is the correction of a historical
error, and the two organisms were never close.

Applied to all three NCBI prior-name classes — `<Synonym>`/`<EquivalentName>`, `<Name>` and
`<Includes>`. The three give the same table, so the class scope needs no separate decision.

A prior genus with no prokaryotic genus record, or resolving to a rank other than genus, has no
family and is excluded. Where a name has more than one prokaryotic genus record, no family is
assigned and the claim is excluded; the candidates are recorded rather than chosen between.

**Supersedes the two hand-named pairs in `results/taxonomy_version_checks.md` §4.** The bound
derives both by rule instead of listing them.

*Measured effect.* Unit: one target species in one habitat. Frame: the 488 habitat panel labels
at the 0.25 prevalence cut, D55's rows excluded. Source: `results/a3_2/family_bound.py`,
`results/prior_genus_family_audit.tsv` (292 synonym-class claims).

| scope | adult_gut | infant_gut | oral | skin | vaginal |
| --- | ---: | ---: | ---: | ---: | ---: |
| current naming only | 74 | 17 | 137 | 28 | 4 |
| D46 as measured, two hand-named pairs | 76 | 17 | 138 | 28 | 4 |
| **D53, the family bound** | **76** | **17** | **140** | **28** | **4** |
| unbounded synonym reading | 87 | 30 | 146 | 31 | 4 |

Identical membership in four habitats and no losses anywhere. Oral gains *Arachnia propionica*
(prevalence 0.438) and *Cutibacterium acnes* (0.289), both formerly *Propionibacterium*, both
Propionibacteriaceae, each other's only congener in oral — a true confuser pair the hand list
missed. *C. acnes* also carries *Bacillus* and *Corynebacterium* as priors, both dropped, so one
species shows the bound separating a true prior from two false ones.

*The 1980 Approved Lists alternative was computed and is not adopted.* It disagrees with the
family bound in both directions — 88 claims it keeps that the family bound drops, 16 the reverse
— and lands at 84/26/145/28/4, closer to the unbounded reading. The wastebasket genera were
themselves validly published and on the Approved Lists (*Bacteroides* 22 claims across 16
families, *Eubacterium* 19 across 8, *Clostridium* 14 across 6), so a date does not exclude them.
Reported as a measured contrast, not as support.

*The family-level movement soft spot was checked and does not apply.* No former Leuconostocaceae
genus appears anywhere in the crosswalk in any name class. The 2020 revision reaches this set
only through the within-family *Lactobacillus* split, retained on three species, with four
cross-family *Lactobacillus* priors excluded including *Lactobacillus rogosae*, now *Lachnospira*.

---

## D54 — Congener relations are unioned across declared sources, 25 November 2026 (resolves Q19)

> **Where D44 declares more than one reference source for a habitat, the congener relation is the
> union of the relations each source supports, subject to D53's family bound.**

No source is chosen over another and source disagreements need no adjudication. This is D46's
existing principle applied one level out: a union cannot remove a confuser.

For oral this unions eHOMD v4.2 and NCBI. The 89 oral labels with no eHOMD mapping contribute
nothing from that source and are covered by NCBI.

*Measured effect: none in this frame.* 13 of the 14 eHOMD/NCBI genus disagreements are
within-family and survive the bound; the fourteenth (*Bacteroidetes* oral taxon 274) sits on a row
with no NCBI family. Oral is 140 with the union and 140 without. The union is adopted because it
cannot remove a confuser, not because it changes a number here.

---

## D55 — The two genus-level panel rows are excluded, and the oral one is reported, 25 November 2026 (resolves Q20)

`genus:Enterobacter` and `genus:Streptococcus` are genus-level entries in a species column. They
are **excluded at the point of use, not deleted**: `habitat_panels/*.tsv` remains the record of
what the profiler emitted, and both rows stay in `results/taxonomy_crosswalk.tsv`, flagged.
Implemented as `EXCLUDED_LABELS` in `results/a3_2/family_bound.py`.

*Measured effect: none.* 76/17/140/28/4 both with and without them, verified by running both
ways. Oral's species-at-cut count falls 158 → 157.

**The oral row must be reported beside the oral result, not only in the exclusion log.**
`genus:Streptococcus` has oral prevalence 0.547258: more than half of oral samples carry
*Streptococcus* the profiler could not resolve to species, contributing no panel member.
*Streptococcus* is a large genus of closely related oral species, and oral is the habitat that
refuses. The oral neighbour sets therefore likely **under-represent *Streptococcus* specifically**,
and oral's true situation is likely **worse than measured, not better**. This is an INFERENCE from
an observed prevalence and is to be stated as one.

*Not covered by this decision.* *Ruminococcus bicirculans* carries no NCBI taxid — a real species
name neither NCBI endpoint resolves. It remains unresolved.

---

## D56 — Adult gut's verdict is indeterminate, and that is final for v1, 25 November 2026

D51 recorded adult gut's verdict as indeterminate and left it "not assigned by this decision".
This decision assigns it: **indeterminate is the v1 answer, not a gap in the v1 answer.**

*Basis.* Adult gut's 30% crossing sits at target depth **T = 24**. The measured per-block range of
required depth is **5 to 125, median 15** (D49, D50, `results/target_threshold_checks.md`). The
crossing lies inside the range the parameter actually takes, close to its median. A verdict that
moves depending on where in a 25-fold measured spread the threshold is placed is not a verdict
awaiting more work; it is a measurement of a quantity that does not transport, which is D50's
finding landing on a case.

*What is reported.* Four habitats resolve, one refuses, one sits at the boundary where the answer
depends on taxon-specific depth requirements. Adult gut's coverage is reported with its crossing
of 24 and the measured range of 5 to 125 beside it, per D51, wherever it appears.

*What this closes.* Adult gut no longer requires the unseen-mass estimator, a scoped Stage 3
extraction, or a calibrated bound form before v1 can state its result.

*What it does not close.* It does not make a wrong "resolvable" verdict acceptable anywhere, and
it does not retire the estimator as a finding. See D57.

---

## D57 — The unseen-mass estimator descends to Tier 2 of the de-scoping ladder, 25 November 2026

D52 authorised the estimator for development and named the outstanding work: it is too
conservative below depth 50, giving up 66 points of coverage at depth 20 to save 5.3 points of
error, because Good-Turing is unstable when few haplotypes have been seen. **That work descends to
Tier 2 of the D9 ladder**, with the trigger set by D58. The gate-test result in D52 stands as a
measured finding and is reported; it is the *development* that descends, not the result.

*What ships instead.* The fixed two-field refusal table of D49, with its values confirmed by D61.

*Three consequences, recorded so they are not discovered later.*

1. **D52's dissolution of D50 lapses.** D52 says the estimator dissolves D50's transport problem,
   because a per-panel estimate makes the 25-fold spread the thing the rule reads rather than the
   thing it must survive. With the estimator at Tier 2 the shipped rule does not read it. **D50 is
   reported as a standing, unaddressed limitation of v1**, and the paper says so.
2. **Q16 turns from moot to binding.** Once the fixed table is what ships, 13 and 7 are the numbers
   the tool uses on every verdict. They need D61, not deferral.
3. **The A-versus-A2 bound-form choice descends with the estimator.** Both forms are margins on
   it. Neither is adopted and neither needs to be. Q15's remaining content is the tolerance
   itself, which is D60.

---

## D58 — D9 descent triggers, 25 November 2026 (supersedes D31)

D31 attached projected calendar dates to the de-scoping ladder. **D31 is not edited; it stands in
the record as the projection that was made on 19 November 2026 and the reason it was replaced.**

D9 requires a date attached to each descent. This decision keeps that requirement and changes
what kind of date it is: **a date stamped when the triggering event occurs, with a calendar
backstop.** Each item descends at its event **or** on its backstop date, whichever comes first.
Until then the date field reads `not yet triggered`, and the descent is recorded in `STAGE_LOG.md`
on the day it happens.

| ladder item | descends at | backstop | date |
| --- | --- | --- | --- |
| Tier 2 — empirical Tier 1/Tier 2 data, the mock-community hunt | Stage 5 exit. It gates K3, so it cannot wait for Stage 6 | 18 February 2027 | not yet triggered |
| Tier 2 — unseen-mass estimator development (D57) | Stage 5 exit | 18 February 2027 | not yet triggered |
| Tier 2 — B6 Qscore comparison | Stage 6 curation half complete against the declared block count | 18 February 2027 | not yet triggered |
| Tier 2 — the one frozen reference encoder arm | the same event | 18 February 2027 | not yet triggered |
| Tier 2 — wider simulation grid | the same event | 18 February 2027 | not yet triggered |
| Tier 3 — wet lab, Shiny, further encoders, full factorial grid | already deferred; no event, they do not re-enter without a new decision | — | — |
| Tier 1 — the defensible core | cannot descend | — | — |

*Why the projection was replaced, measured rather than asserted.* Unit: one logged activity.
Source: `STAGE_LOG.md`, 18–25 November 2026.

| stage | D31 projected exit | what the log records |
| --- | --- | --- |
| Stage 2 | 10 Dec 2026 | A2.1 19 Nov, A2.8 23 Nov; A2.9 outstanding |
| Stage 3 | 24 Dec 2026 | A3.1 and A3.2 both began 24 Nov — ~30 days early |
| Stage 4 | 7 Jan 2027 | all five A4 parts 23 Nov — ~45 days early |
| Stage 5 | 21 Jan 2027 | `FROZEN_RULES.md` drafted provisionally 23 Nov; not frozen |

**The projection erred in the direction that matters.** Four stages ran weeks ahead of it, so
dates derived from it would have left Tier 2 items standing after the work they waited on had
passed, and would have descended nothing genuinely late. The one thing actually blocked — A2.9,
and with it Stage 2's exit — was blocked by an undeclared tolerance that no calendar date would
move.

*Why a backstop and not pure event triggers.* An event trigger cannot fire if the event never
arrives, which reaches "a ladder with no dates is a document, not a mechanism" by a different
route. **Stage 5 exit is the load-bearing event**, carrying two of the five items, and it cannot
occur while `FROZEN_RULES.md` is provisional.

*D31's reference schedule for Stages 2 to 8 is removed, not revised*, because revising it
reproduces what failed. Stage exits are recorded in `STAGE_LOG.md` on the day they occur. **D20's
10 December 2026 date for A1.7 is unaffected** and is in any case satisfied: D33 records A1.7
running 19 November 2026, 21 days early.

---

## D59 — D13's 10% is a per-depth rate, 25 November 2026 (resolves Q24)

> **D13's maximum wrong-"resolvable" rate of 10% is measured per depth stratum. No depth stratum
> the rule answers may exceed it. The pooled rate across depths is reported descriptively and is
> not the guarantee.**

*This declares what D13 already was rather than choosing between two readings.* D13 reads: "From
the five-depth error curve (R² = 0.98) this corresponds to a reference depth of **12.4 independent
organisms per species**." A curve whose x-axis is depth and whose y-axis is error rate is a
per-depth object by construction, and reading 10% off it at depth 12.4 is a statement about the
error rate *at* a depth. **The pooled reading is the novel one.** Nobody declared it; it appeared
later as a convenient summary.

*Why the per-depth form is the stronger claim, and belongs in the paper as one.* A pooled
guarantee of 10% is compatible with a stratum at 30% hidden behind a comfortable average. A
per-depth guarantee says no stratum exceeds tolerance. For an instrument whose stated purpose is
refusing to guess, and for a paper whose thesis is that the field publishes region advice from
under-examined evaluations, **the stronger form is the thing the paper is selling.** It is a
selling point, not bookkeeping.

*What the measurement says.* Unit: the (block, span, depth, replicate) draw. Frame: 140 cells, 20
blocks × 7 spans, target-only subsampling at 20 depths from 2 to 125, 100 replicates, 240,400
draws, margins fitted leave-one-block-out so every figure is out of sample. Source:
`results/unseen_mass_calibrated.py`.

Error on the "resolvable" branch, fixed T = 13, by depth:

| depth | 13 | 15 | 20 | 25 | 30 | 40 | 50 | 65 | 80 | 100 | 125 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| error | **9.80%** | 9.09% | 7.01% | 5.71% | 5.70% | 4.35% | 3.80% | 2.71% | 1.96% | 1.38% | 0.50% |

Monotone decreasing, so **the rule's worst answered depth is its own threshold.** Below depth 13
it answers nothing.

**A threshold derived as "the depth where error equals the tolerance" will always sit at the
tolerance at that depth. 9.80% at depth 13 is the signature of a correctly derived threshold, not
a defect.**

*The required sentence, and the forbidden one.* The rule is **"at the tolerance at its threshold
depth, below it at every greater depth"**. It is never "clears D13". At depth 13 the margin to the
limit is 0.2 points on 140 cells × 100 replicates, so the effective independent n is of order 140
and the interval spans 10%. That is a null result and is reported as inconclusive.

*Consistency, explicitly not corroboration.* D13's curve puts 10% at depth 12.4; at depth 13 it
predicts just under 10%; the calibrated run measures 9.80%. **Both figures come from the same
`gLM-screened` data by different computations, so this is a check that the arithmetic agrees, not
a second source agreeing.** It may not be reported as corroboration.

*The pooled figure, reported descriptively.* Pooled over all depths the rule's wrong-"resolvable"
rate is **5.50%** (n = 83,107 calls) against the naive rule's 10.36%. A user asking "how often is
it wrong" means this number, and withholding it reads as evasion. It carries one qualification
wherever it appears: **the fixed rule abstains on 100% of draws at depths 2 to 12, and at every
depth at or above 13 its figures are identical to the naive rule's**, so the pooled 5.50% is
earned by declining to answer the shallow depths rather than by answering them better.

---

## D60 — A secondary error tolerance, subordinate to D13, 25 November 2026 (resolves Q15)

D13 governs wrong "resolvable" verdicts and is silent on the other branch. The silence was
deliberate and the asymmetry is real: a wrong "resolvable" verdict propagates into published
identifications, while a wrong "not resolvable" verdict costs the user an assay they could have
run. Not governed is not the same as does not matter.

> **The rate of wrong "not resolvable" verdicts is reported against a secondary tolerance of 25%,
> measured per depth stratum as in D59. It is explicitly subordinate to D13 and is reported rather
> than guaranteed.**

*Why looser.* The two branches have different costs, stated above. It is a different standard
applied to a different failure, not a weaker standard applied carelessly.

*Why reported rather than guaranteed.* A guarantee on the second branch would licence the rule to
trade primary error for secondary coverage, which is the trade D13 exists to forbid.

*What the quantity is, precisely.* **Error among refusals**: wrong "not resolvable" verdicts
divided by all depth-based "not resolvable" verdicts. It is **not** over-refusal, which has a
different denominator — see below.

*Measured.* Same unit, frame and source as D59.

| depth | 13 | 15 | 20 | 25 | 30 | 40 | 50 | 65 | 80 | 100 | 125 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| error among refusals | 3.60% | 4.14% | 4.84% | 7.09% | 9.34% | 11.77% | **17.17%** | 3.00% | 0.00% | 0.00% | 0.00% |

Every stratum clears 25%. Worst stratum 17.17% at depth 50 (n = 2,819 calls), margin 7.8 points.
Pooled 6.29% (n = 31,293 calls), reported descriptively as in D59. The concentration is in
*sphingomonas* and *stenotrophomonas*, whose truth is resolvable but whose thinned target
overstates the deficit.

*Taxonomic refusals are excluded from this denominator.* Refusals carrying D65's reason are not
counted in the rate. Given the declared reference source genuinely holds one taxon for both
labels, `not_resolvable` is correct at that reference resolution — such a refusal cannot be
wrong, and leaving it in the denominator would dilute the rate with cases that are not capable of
error. Their count is reported separately.

*Over-refusal is ungoverned, deliberately, and reported.* Over-refusal is a different quantity:
draws where the observed data would have given the right verdict and the rule declined to give
it, divided by all draws in the stratum. Below depth 13 the fixed rule **abstains**, issuing no
verdict, so those draws never enter the error-among-refusals denominator. **This tolerance is
silent about them.** No tolerance is declared on over-refusal, because it is a coverage cost
rather than a correctness failure and a tolerance on it would licence the forbidden trade. It
must nevertheless be reported wherever the rule's coverage is reported: on brucella at depths 2
to 12, 7 hard cells, the fixed rule serves 0.0% and **refuses unnecessarily 99.0%** of cases it
could have served correctly (`results/confusion_brucella_rhizobium.md`).

---

## D61 — The refusal rule's depth values, 25 November 2026 (resolves Q16)

> **Deposits tier: target depth 13, minimum neighbour depth 13. Genome tier: target depth 7,
> minimum neighbour depth 7. All four fields are declared values, not transcriptions. All ten
> rows of the rule table keep `status=provisional` with D49's wrong-form caveat until the Stage 6
> freeze under D29.**

*Why this is a confirmation and not a transcription.* Under D59 the deposits-tier value is the
depth at which measured per-depth error, 9.80%, sits at D13's declared 10% — which is what D13
derived 12.4 to be.

*The genome tier's 7, derived in full.* Written out here so a reader can reconstruct it without
opening three other entries.

| step | value | unit | source |
| --- | --- | --- | --- |
| D13's declared tolerance | 10% | maximum rate of wrong "resolvable" verdicts, per depth stratum under D59 | D13 |
| depth that tolerance implies | **12.4** | independent organisms per species, on the `gLM-screened` frame with **one 16S sequence contributed per organism** | D13, five-depth error curve, R² = 0.98 |
| ÷ the copy-set multiplier | **2.00×** | effective independent organisms per organism contributing its **full copy set**, relative to one organism contributing one sequence | A1.7, recorded in D33 |
| = depth in the genome tier | **6.2** | organisms per species, complete-genome tier | D33 |
| ceiling | **7** | organisms per species | D41 |

*Two qualifications that travel with 7 wherever it appears.*

1. **The multiplier is an information-equivalence measurement, not a direct error refit.** D20
   asked for the error curve to be refitted on the complete-genome tier. What was refitted is the
   haplotype-discovery curve that drives the error, because the complete-genome tier carries no
   resolvability outcome to regress against — those outcomes exist only for the gLM blocks, on 16S
   deposits. A direct refit needs resolvability outcomes on complete-genome panels, which is
   Stage 3 and Stage 6 work.
2. **Why 2.00× and not the 5–7× the raw copy count suggests.** A genome carries a median of 3.95
   16S copies but only **1.42 distinct sequences** — copies collapse to 47% as many distinct
   sequences, so the raw count overstates the information by about half before any statistical
   argument (D33).

*Why two fields per tier rather than one, recorded verbatim from D49 because it is the finding
and not a hedge:* **the data does not say 13 is wrong and 72 right, it says both fixed values are
the wrong form.** Thinning the target is far more damaging than thinning a neighbour — a 4× ratio
of wrong-call rates at fixed depth 2, 0.4537 against 0.1198. D57 records why the better form is
not in v1.

*Live exposure.* Three of the ten rows are live; R06 and R08 are `applicable=no` under D43.

---

## D62 — The keying statistic's conditionality is reported wherever a verdict appears, 25 November 2026 (resolves Q14)

> **Both candidate keying statistics are reported for every habitat, as a standing sensitivity,
> wherever a K2 verdict or a coverage figure appears. Neither is presented alone.**

D29 selects `min_depth`, marks the selection provisional, and freezes it at the end of Stage 6.

*Why standing rather than only where it bites.* Oral is the headline habitat, the one that
refuses, and the refusal is the finding the paper leads with. That verdict rests entirely on a
statistic selected on 8 heterogeneous panels with a panel random-effect SD of 1.82 to 3.59 in
log-odds, not frozen until Stage 6 exits. It costs nothing: both numbers are already computed.

---

## D63 — A3.1's extraction route and the boundary-audit sample, 25 November 2026 (resolves Q21)

> **The locked primary 16S extraction reads RefSeq's annotated rRNA features, with no per-species
> cap. The §3.1 boundary audit runs on whole assemblies for one species per genus — N = 135 —
> drawn as the species with the most complete RefSeq genomes in each genus.**

*Why no cap on the primary route.* Measured on `GCF_000012825.1` (*Phocaeicola vulgatus*, taxid
821): `*_rna_from_genomic.fna.gz` is **6,983 bytes** against **1,533,562 bytes** for
`*_genomic.fna.gz`, a factor of 220. Over the census's 17,596 complete-genome assemblies
(`results/a3_1/assembly_census.tsv`, n = 483 species) the feature route is of order **123 MB**
against **26 GB**. *Escherichia coli*'s 5,597 assemblies become parsing rather than a sample-size
problem. The route adds no dependency: A1.7 already uses it.

*Why N = 135, and why it is derived rather than chosen.* Of 483 panel species, **309 have at
least one complete RefSeq genome**, and those 309 fall in **135 distinct genera** (174 genera over
all 483 species; 64 families). What the audit measures is whether NCBI's annotation calls 16S
boundaries consistently, and the thing that would make it inconsistent is taxonomic — annotation
behaviour varies by clade — so the sample must span clades rather than species. One species per
genus covers every clade that has a complete genome at all, and the sample size is then a property
of the panel set rather than a figure someone picked. **Family-level stratification, N = 64, is
held in reserve** if 135 proves too many.

*Why the cap question is smaller than it looked.* The frequency spectrum — what the unseen-mass
work reads, and what truncation would damage — comes from the **uncapped** feature route. The
audit sample only has to support a boundary comparison.

*Why the audit cannot run on the feature route at all.* The feature file holds the extracted
feature and nothing else. `location=complement(346721..348248)` records where it came from, but
the flanking sequence is absent, so a second caller has no sequence on which to call a different
boundary. All seven 16S copies in the measured assembly are exactly 1,528 nt, so the file cannot
even exhibit boundary variation.

---

## D64 — The boundary audit's second method is `barrnap`, 25 November 2026 (resolves Q23)

> **The §3.1 boundary audit's second extraction method is `barrnap`. `cmsearch` with Rfam RF00177
> is rejected, on the ground that it is not independent of the primary method.**

*The measured ground for rejecting `cmsearch`.* Every 16S record in `GCF_000012825.1` carries
`db_xref=RFAM:RF00177` — the same Rfam covariance model. **NCBI's annotation pipeline already used
it.** Running `cmsearch` with RF00177 would audit this pipeline's application of that model rather
than provide an independent call. `barrnap` uses its own HMMs and is independent, which is the
only property that matters for an audit. V-Xtractor targets variable regions rather than
whole-SSU boundaries, which is not what §3.1 asks to audit.

*The generalisable point, and it belongs in the methods.* **The independence of a validation
method must be established rather than assumed from its reputation.** RF00177 is the reference
standard for 16S, which is exactly why it is the wrong second method here: its authority is what
got it into the primary annotation. A reviewer will make the same assumption, so the methods
section states the `db_xref` evidence rather than only the conclusion.

*Dependency scope.* `barrnap` is an external binary, not an R package. The package's `Imports`
are untouched — Biostrings, data.table, jsonlite, cli, yaml, testthat stand. The dependency is on
the analysis environment.

---

## D65 — Labels that share one reference taxon, 25 November 2026 (resolves Q22)

> **Where the declared reference source holds one taxon for two labels the prevalence source
> distinguishes, both labels are kept. The engine returns `not_resolvable` with the reason *the
> declared reference source holds one taxon for both labels*. Such refusals are reported as a
> count and are excluded from D60's error-among-refusals denominator.**

`abstain()`'s three verdicts are unchanged — `resolvable`, `not_resolvable`,
`insufficient_evidence` — so this is not a method change. What is added is a reason value.

*The cases.* 485 panel labels carry a taxid and resolve to 483 distinct taxids. Both collisions
sit inside a single habitat, so in each case the two labels are each other's congener while
drawing one reference set. Source: `results/taxonomy_crosswalk.tsv`, NCBI retrieved 24 November
2026 under D44.

| labels | taxid | NCBI name | habitat |
| --- | ---: | --- | --- |
| `Adlercreutzia equolifaciens`, `Adlercreutzia equolifaciens_1` | 446660 | *Adlercreutzia equolifaciens* | adult_gut |
| `Micrococcus aloeverae`, `Micrococcus luteus` | 1270 | *Micrococcus luteus* | skin |

The first is MetaPhlAn's SGB suffix — two clades the profiler distinguishes that NCBI treats as
one species. The second is a reclassification.

*Why not lumped under a generalisation of D45.* D45 says the analysis unit is the coarsest unit
**the prevalence source** can resolve. In D45's case the prevalence source was the coarser one —
the profiler could not call *L. mulieris* — so one prevalence number already covered both labels
and the lumped unit had a well-defined prevalence. **Here the prevalence source is the finer one,
so there are two prevalence numbers and no way to combine them: prevalence is a share of samples
and does not add.** Combining them needs co-occurrence data this project does not have. Lumping
is not merely undesirable, it is unavailable. Both pairs sit near the 0.25 cut, so an undefined
combination step there could move panel membership.

*Why the reason matters more than the verdict.* `not_resolvable` alone would read as a claim that
16S cannot distinguish the two organisms. The true situation is that the declared reference source
holds them as one organism — a taxonomy disagreement, not a sequence fact. The reason field keeps
the output from asserting the stronger claim, and it tells the user the obstacle is reference-source
taxonomy rather than reference depth, which is actionable in a completely different way. It also
preserves the profiler's distinction in the record, which is itself one of the paper's findings:
D44's two declared versions disagree about how many organisms are present.

---

## D66 — Zero versus missing, a standing check, 25 November 2026

D11 declares three standing checks — unit, leakage, frame. D47 adds taxonomy version. This adds a
fifth.

> **Every count distinguishes a measured zero from a failed query. A request that did not succeed
> is never recorded as a count of zero, and a count of zero asserts that the query succeeded and
> returned nothing.**

*The case that forced it.* On 24 November 2026 `results/a3_1/census_assemblies.py` recorded
`complete_or_chromosome = 0` for **all 483 panel species**. The level filter was sent as a
comma-joined list, which the NCBI endpoint rejects with HTTP 400; the rejection arrived in a field
named `error` while the code tested only `errors`; and `int(d.get("total_count") or 0)` turned the
unanswered request into a measurement of none. Had it stood, the complete-or-chromosome tier would
have read as empty in every habitat. The repair moved 174 species at zero to 165, and 108 clearing
D43's tier of 7 to 114.

*Why it belongs beside the other four rather than in a code comment.* It is the same class of
error as a unit mismatch: the number is well formed, nothing crashes, and the defect is invisible
in the output. Each of the existing checks was adopted after one instance; this is one instance.

*Implemented where it has been found.* `census_assemblies.py` now separates an error body under
either key, a genuine zero (the endpoint returns an empty object), and an unexplained answer,
which is recorded as an error rather than coerced. **Nothing else has been swept for the same
pattern**, and that sweep is outstanding work rather than a completed check.

---

## D67 — The freeze digest is md5, 25 November 2026 (resolves Q17)

> **The frozen rule table's digest is md5. No cryptographic-hash dependency is added.**

*Rationale, recorded now against the objection it will draw later.* The digest's purpose is to
detect accidental change to a frozen table between Stage 5 and Stage 7 — a file edited,
regenerated or reordered. It is not a defence against an adversary constructing a collision, and
this project has no threat model in which one exists. `tools::md5sum` is in base R; sha256 needs
`digest` or `openssl` in `Imports`, against an implementation plan that fixes the package's
dependencies at Biostrings, data.table, jsonlite, cli, yaml and testthat. Git content addressing
is already a layer underneath, and the `algorithm` field plus the comparison guard in
`refusal_rule_frozen()` stop the label drifting from the computation. The swap to sha256 is a
one-line change if it is ever wanted.

*When it binds.* The digest is recorded when the table is frozen. Per D29 that is the **end of
Stage 6**, not Stage 5.2 — Stage 5 still writes `FROZEN_RULES.md` with the keying statistic marked
provisional and the freeze date set at Stage 6's exit. Nothing is recorded before then.

---

## Amendment to D21 — illustrations

Append to D21:

> D21 governs illustrations as well as numbers. A worked example in a decision must be drawn from
> a retrieved record and cited the same way a number is. An example supplied from recall is the
> same failure as a number supplied from recall, in a less obvious place.

---

## Correction to D44's worked example

D44 currently illustrates the version rule with *Prevotella melaninogenica* → *Segatella*. **NCBI
has not made that move**: taxid 28132 is still *Prevotella melaninogenica* as retrieved 24
November 2026, and "Segatella melaninogenica" returns no hits. The rule is unaffected; only the
illustration is wrong, and the panels use the *Prevotella* label so no number changes.

Replacement, verified against the retrieved record:

> ***Bacteroides vulgatus* → *Phocaeicola vulgatus***. Taxid 821, carrying `Synonym: Bacteroides
> vulgatus Eggerth and Gagnon 1933 (Approved Lists 1980)`.

This is the pair D46 exists to handle, so it illustrates the rule and its motivating case
together. The alternative, *Prevotella copri* → *Segatella copri* (taxid 165179, carrying
`Synonym: Prevotella copri Hayashi et al. 2007`), is equally correct and additionally shows the
retrieval asymmetry, being one of the 41 labels forward name search cannot reach.

---

## D68 — The primer tables are normalised into oligos and assays, 25 November 2026 (resolves Q25)

Neither shipped schema is adopted.

> **`oligos.tsv`, one row per primer:** name, direction, sequence, citation, degeneracy.
> **`assays.tsv`, one row per assay:** assay name, forward oligo name, reverse oligo name,
> expected span, read layout.

*Why both earlier forms were wrong, and why the split fixes both.* Each had a defect the other
avoids.

- **The wide form** (`name, forward, reverse`, as the shipped file has it) **duplicates a
  sequence wherever an oligo is reused.** 515F pairs with 806R and with others, so its sequence
  would sit in several rows, and a typo in one copy diverges from the others silently.
- **The long form** (`name, direction, sequence`, as `primer_columns()` has it) **cannot express
  which forward oligo belongs to which reverse.** Pairing has to go through `expected_span`,
  which is why a span carrying two forward oligos could only be reported as an ambiguity rather
  than resolved — the format has no way to say.

Naming both oligos explicitly on the assay row makes pairing a **reference rather than an
inference**. Two forward variants for one span stop being an ambiguity and become two ordinary
assay rows.

*Sequencing.* The primer table currently holds no data rows, so this change costs nothing now and
would be expensive once primers are populated under A2.3's verification rule. It is scheduled
**after** the A3.1 extraction and is not on the critical path to the five-habitat run.

*What it replaces in code.* `cli_assays_from_primers()` becomes a join across the two tables.
Its refusal of "2 forward oligos for one span" is **deleted, not retained**: under this form that
case is representable, so refusing it would be wrong.
