# Regioneer — DECISIONS

**Status:** active. **Last entry:** D21, 19 November 2026.

This file is the project's frozen record. Everything in it is settled and may be relied on
without re-derivation.

**Editing rules.**

- Only the project lead edits this file. Coding agents read it and never modify it.
- Entries are append-only. A decision is never edited in place and never deleted.
- To change a decision, add a **new numbered entry** that supersedes the old one by number,
  stating what new evidence justifies the change. Mark the superseded entry
  `SUPERSEDED BY Dnn` on its first line, leaving its text intact.
- A matter not recorded here is not decided. Open matters live in `OPEN_QUESTIONS.md` and are
  resolved only by being written into this file.

**Governing documents.** `01_Regioneer_Benchmark_and_Tool_Protocol.md` (v1.0, 7 Nov 2026, to
become v1.1 under D1–D10); `REGIONEER_IMPLEMENTATION_PLAN.md` v1.0;
`REGIONEER_ACTIVITY_PLAN.md` v1.0.

---

## Scope of the project, for orientation

Regioneer answers one question: given a target species, a declared or habitat-supplied neighbour
panel, and assays the user can actually run, **can these organisms be told apart — and if the
reference data is too thin to say, refuse and say why.**

It is not a region recommender. The ranking product is closed (regret 0.57–0.65 pp at a 37–44%
best-region hit rate). Learned representations are closed for frozen encoders. H1 — the
preferred assay varies by panel — survived and is the warrant for computing per case rather than
publishing a rule.

---

## D1–D10 — Protocol edits, 19 November 2026

These ten edits convert `01_Regioneer_Benchmark_and_Tool_Protocol.md` from v1.0 to v1.1. They
are applied by activity A0.2 and by nothing else. No other edit to the protocol is authorised.

**D1 — §11.3, ceiling aggregation.** `A_ceiling` is computed **per evaluation fold**, using that
fold's weights, and aggregated by the same nested-mean scheme used for U in §11.1. Add: *the
whole-population ceiling is a descriptive property of the reference library and bounds nothing.*
*Basis:* as v1.0 defines them, the pooled ceiling does not bound the per-fold mean it is quoted
against. Two-fold counterexample — fold 1 target `a` / neighbour `b`, fold 2 target `c` /
neighbour `a` — gives an attainable U of 1.00 against a pooled ceiling of 0.75, because pooling
manufactures collisions present in no fold. This is the mechanism behind the 3-of-66 cells that
exceeded the ceiling in the gLM work.

**D2 — §7.2, eligibility unit.** Replace "≥5 distinct genome/isolate groups per species" with a
two-part, **assay-dependent** criterion: (a) isolate groups per species, and (b) **distinct
observed-amplicon haplotypes per species at the evaluated assay**. State explicitly that a block
may be eligible at V1–V3 and ineligible at V4.
*Basis:* with 92% exact-sequence overlap, isolate-group count and distinct-haplotype count are
very different quantities, and it is the second that determines whether a block can support a
sequence-disjoint split. A single number cannot express an assay-dependent criterion.

**D3 — §7.1/§7.2, two sampling frames.** Declare `frame_full` (all blocks, including those with
≤4 target haplotypes) and `frame_eligible` (the diversity-curated subset). Low-haplotype blocks
are data, not curation failures.
*Basis:* a diversity-eligibility rule excludes exactly the intrinsically ambiguous panels that
§7.1 requires be included and that the resolvability endpoint exists to characterise. Operational
assignment of endpoints to frames is D15.

**D4 — §9.3, new Gate 6.** No generalisation claim from an evaluation whose train/test
exact-sequence overlap has not been measured and reported. This promotes §9.3's existing
reporting requirement to a blocking gate.
*Basis:* the quantity is large (92%), invisible by default, and decisive.

**D5 — §10.1, leakage diagnostic.** Baseline B2's exact-match score is **printed adjacent to
every headline accuracy**, not reported only in a baselines table.
*Basis:* B2 at 90.3% against 96.2% for the best method is the single number that tells a reader
how much of a result is lookup. It is already a mandatory baseline; only its placement changes.

**D6 — §10.2, learned representations.** Reduce to one frozen reference encoder plus the
random-projection control, held in a separate analysis repository. Not a runtime dependency of
the package.
*Basis:* a 256-dimension random projection of k-mer counts scored 96.2%, above all four learned
models. The learned space is doing no representational work. H3 is **deprioritised on a
cost-versus-evidence basis resting on that control** — it is not recorded as refuted.

**D7 — §11, endpoint order.** Primary endpoint: **per-panel resolvability with abstention**.
Secondary: U and recommendation regret, with top-k hit rate always reported alongside regret.
*Basis:* difficulty is near-binary on shared haplotypes — a 13-point swing between divergence
strata against a method gap of ≤0.25 pp in every stratum; method identity explains 0.30% of
variance in accuracy against 96% for the ambiguity ceiling.

**D8 — §15, output form.** The recommendation output is a **tie-set** — the assays statistically
indistinguishable from the best under the prespecified 0.01 tolerance — plus an abstention flag.
Not a rank, and not a bare refusal.
*Basis:* a 37–44% best-region hit rate at 0.57–0.65 pp regret means the choice usually does not
matter. A tie-set states that honestly; a rank does not.

**D9 — §16, de-scoping ladder.** Insert the following, with a **date** attached to each descent:

- *Tier 1, the defensible core:* curated blocks under D2/D3; Track R regions and Track A assays
  for V4, V3–V4, V1–V3 and full-length; baselines B0–B5; both evaluation regimes; resolvability,
  abstention, U, regret and hit rate; error-free plus one error profile. This is a complete paper.
- *Tier 2, add if time allows:* B6 Qscore comparison; the frozen reference encoder; wider
  simulation grid; empirical Tier 1/Tier 2 data.
- *Tier 3, deferred explicitly:* prospective wet-lab validation; Shiny interface; additional
  encoders; the full factorial stress grid.
  *Basis:* Gates 1–5 all check validity; none forces de-scoping. The project's largest unmanaged
  risk is scope, not correctness.

**D10 — §18, interpretation branch.** Record that the "if classical methods win" branch is
taken, and that its consequence is a **pure-classical runtime**: no torch, no checkpoints, no
GPU, no `trust_remote_code`.

---

## D11 — Standing checks, 19 November 2026

Applied to every reported quantity, in code where possible rather than by discipline.

1. **Unit check.** Every quantity states its unit of analysis and confirms that unit matches the
   unit of the decision it informs.
2. **Leakage check.** Every accuracy is reported beside B2.
3. **Frame check.** Every count states which frame it was computed on.

*Basis:* three of this project's binding errors have been unit-of-analysis mismatches — a pooled
ceiling against a per-fold accuracy, eligibility in isolate groups where haplotypes are
operative, and species coverage where the tool operates per panel. One check catches all three.

---

## D12 — Kill criteria, 19 November 2026

**K1.** If no estimator produces a one-sided lower bound with out-of-sample coverage ≥ 0.93,
Regioneer ships a point estimate with a depth-keyed abstention rule, and the statistical
contribution is replaced by the limit result. *The tool still ships.*

**K2.** If panel-level coverage at the D13 tolerance is below 30% on an unselected frame, the
deliverable is a limit result plus a calculator, not a service.

**K3.** If no independent empirical tier (mock community with primer metadata) can be secured,
all claims are capped at in-silico and the title says so.

**K4.** If fewer than 20 blocks survive curation in `frame_full`, report a case series under
§7.1's own instruction and make no population claim.

---

## D13 — Error tolerance, 19 November 2026

**The maximum acceptable rate of wrong "resolvable" verdicts is 10%.**

From the five-depth error curve (R² = 0.98) this corresponds to a reference depth of **12.4
independent organisms per species**. The curve was fitted on the `gLM-screened` frame with one
16S sequence contributed per organism; both qualifications travel with any use of the threshold.

The alternatives considered, with the depth each requires and the coverage each implies:

|     tolerance |          depth | species coverage, `gLM-screened` 16S deposits | species coverage, complete genomes |
| ------------: | -------------: | ----------------------------------------------: | ---------------------------------: |
|           20% |            2.5 |                                          100.0% |                              84.0% |
|           15% |            4.8 |                              95.7% (at depth 5) |                 69.1% (at depth 5) |
| **10%** | **12.4** |                   **85.1% (at depth 12)** |      **39.4% (at depth 12)** |
|            5% |           62.8 |                             50.0% (at depth 63) |                12.8% (at depth 63) |

*Basis for 10%.* At 15% the tool is wrong about one verdict in seven, which is not defensible
for an instrument whose stated purpose is refusing to guess. At 5% the required depth is reached
by only half the species in a set already selected for good sampling, and by one species in
eight on complete genomes — the rule would refuse almost always. 10% is the strictest tolerance
that leaves a usable instrument.

**This tolerance was declared before panel-level coverage was computed, and may not be revised
in response to a coverage result.** Any revision requires a new numbered decision stating what
new evidence — not what inconvenient finding — justifies it.

*Why blind declaration matters:* choosing the tolerance after seeing what it costs in coverage
is choosing the tolerance that makes the coverage look acceptable. That is the
threshold-selected-to-flatter-the-result failure, and this project has already caught one
instance of it.

---

## D14 — Primary estimand, 19 November 2026

**Resolvability is primary, with the calibration slope as the declared target.** A flexible
calibration curve is a stretch goal and is not the design target. The method contrast is
retained as a **declared, powered secondary**.

*Basis:* a flexible curve requires roughly double the blocks of a slope and more than the method
contrast itself, so drift from slope to curve is the mechanism by which the curation budget
blows. The method contrast is answered three times over — the gLM locked test at 20 blocks, the
hard panels at 13, and Step 1c across seven spans — with no interval anywhere excluding zero in
the encoder's favour.

*Reporting consequence:* the method contrast is quoted at the **`frame_eligible` n**, not the
full-frame n. At gLM's 70% exact-disjoint eligibility rate, 72 full-frame blocks give the
contrast ±1.43 pp, not ±1.21.

---

## D15 — Frame assignment, 19 November 2026

Operational assignment of the two frames declared in D3:

| Endpoint                               | Frame                                                 |
| -------------------------------------- | ----------------------------------------------------- |
| Resolvability, abstention, coverage    | `frame_full` — all blocks, including low-haplotype |
| Method contrast, generalisation claims | `frame_eligible` — diversity-curated subset        |

Neither frame's result may be used to support the other's claim. The two evaluation **regimes**
(isolate-grouped, sequence-disjoint) are an orthogonal axis to the two **endpoints**; report the
2 × 2 explicitly and describe it as *dual primary with distinct estimands*, not "co-primary",
which in trial usage means both must succeed. No multiplicity adjustment is required, precisely
because the claims differ.

---

## D16 — Asset provenance, 19 November 2026

gLM findings are **cited, never re-derived**. The 8,000-row subsampling grid is imported for
activities A1.2–A1.4 only, carrying the frame label `gLM-screened` on every output. The 20 gLM
grid blocks are **development-only**. The reference store is rebuilt under a Regioneer manifest.

*Basis:* the four asset classes have different standing. Findings are results of a completed
study; the grid is the defined input to three re-analyses; the blocks are selection-biased; the
store was built for 31–107 nt spans with no primers, which is not Regioneer's unit.

---

## D17 — Evaluation set independence, 19 November 2026

**No gLM block enters Regioneer's evaluation set.** Evaluation blocks are sampled from a
declared habitat frame **without** the ≥10 target / ≥5 neighbour isolate screen, deliberately
including low-depth and low-haplotype species.

*Basis:* two independent reasons. The screen is precisely what makes every coverage number an
upper bound, and Regioneer's central claim is a claim about the coverage distribution — it
cannot be made on a set selected for good coverage. Separately,
`phase4_locked_test/test_blocks.json` is gLM's locked test set and must not be re-mined.

*Scope:* this bars reuse of the **selection**, not of individual species or sequences. Overlap
of particular organisms between the two projects is expected and acceptable.

---

## D18 — Locked-test intersection check, 19 November 2026

Before any Stage 1 result is written up, confirm and record whether the 20 grid blocks intersect
`phase4_locked_test/test_blocks.json`. Record the result in `STAGE_LOG.md` **whichever way it
falls**.

---

## D19 — Frame labelling, 19 November 2026

Every coverage, depth or abstention number states its frame. **`gLM-screened` is an explicit
frame name, and a number carrying it may never be quoted as a general rate.**

*Basis:* the 94 species passed a screen requiring ≥10 isolates for a target and ≥5 for each
neighbour. The deposit-tier coverage table reports 100% at depth 2 and 95.7% at depth 5 — it is
substantially reporting its own inclusion criterion.

---

## D20 — Copy-aware analysis, 19 November 2026

**Copy-aware analysis is retained as a restricted sub-analysis, pending activity A1.7.**

The 39.4%-at-depth-12 figure applies an error curve fitted where each organism contributed one
16S sequence to a tier where each organism contributes its **full copy set** (typically five to
seven copies). The curve is therefore conservative in that tier and the equivalent threshold is
below 12. A1.7 refits the error curve on the complete-genome tier using full copy sets, and
**measures** the effective multiplier — between 1× and 5–7×, since within-genome copies are
correlated — rather than assuming either end.

A1.7 is **new data collection, not a re-analysis**: it requires NCBI queries and copy-set
extraction, and nothing supporting it exists on disk. Its activity prompt must say so.

**If A1.7 has not run by 10 December 2026, copy-aware analysis descends to Tier 2 of the D9
ladder** and the main claim is made on the haplotype calculation alone.

*Related finding, recorded for the record:* the gLM screen selected on 16S isolate count, not on
complete-genome count. Deposit-tier coverage is therefore near-tautological, while
complete-genome coverage is the least contaminated of the three figures. The number that looks
worst is the most trustworthy.

---

## D21 — Persistence of decision-relevant numbers, 19 November 2026

Any number that informs a decision is persisted to `results/` with its inputs, method and
retrieval date, **in the same session that computes it**, and logged in `STAGE_LOG.md`. Numbers
reported only in conversation are not evidence and may not be cited in any decision, memo or
manuscript.

*Basis:* the complete-genome counts underpinning D20 were computed, reported, and used to argue
for removing an entire analysis from the protocol — then written only to `/tmp` and lost within
hours, at which point they could not be verified from the repository at all.

## D22 — A1.2 outcome and design, 19 November 2026

  The modelling estimand is the wrong-call rate among evaluations whose truth is not resolvable
  (Q4 option 1), fitted at row level — logistic, panel random effect, min_depth and mean_depth as
  competing predictors, with thinned_role and the thinned species' full depth as covariates. The
  reporting estimand is the error rate among called-resolvable verdicts (Q4 option 3), computed
  at evaluation level, which is the quantity D13 is written against. Q4 option 2 is excluded: the
  joint rate is the product of the error mechanism and the prevalence of non-resolvable panels in
  the frame, so it moves when curation moves and cannot key an abstention rule. The grid is
  extended with k ∈ {1,2,3} thinned neighbours as a secondary contrast varying the mean at fixed
  minimum with role held constant.

  *Basis:* cell-level aggregation forces the outcome to 1 − resolvable_full, a panel-level
  constant, destroying the depth signal. Collinearity was tested and rejected (r = 0.268 overall,
  0 of 20 panels above 0.9, min_depth explaining 7.2% of variance in mean_depth).

*Recorded on execution:* conditioning on truth-not-resolvable reduces the modelling set from 20
  panels to 8; the other 12 have no non-resolvable span. Out-of-sample splits are therefore 4/4,
  not the 10/10 of the original A1.2 contract. See OPEN_QUESTIONS Q5b.

## D23 — Pre-dispatch unit check, 19 November 2026

  D11's unit check applies to every activity prompt before dispatch, not only to outputs. Before
  executing an activity, every quantity named in its prompt is checked against D11: does the
  stated unit match the unit of the decision it informs? A prompt that does not name a unit is
  defective and is logged and queried rather than executed.

  *Basis:* A1.2's prompt said "error rate" without naming its unit. The agent aggregated to cell
  level, where the outcome is forced to 1 − resolvable_full and carries no depth signal, and a
  full run was wasted. This is the fourth unit-of-analysis error in the project and the first
  located in a prompt rather than an output.

---

> **D24–D31 were written by the coding agent on 19 November 2026 under explicit authorisation
> from the project lead** ("if you know the answers just go ahead and put it there and go on,
> you have my permission"), departing from this file's standing rule that only the project lead
> edits it. Each entry states the evidence it rests on. They are open to revision by a later
> numbered decision like any other entry.

## D24 — Q2, a queried species with no usable records, 19 November 2026

A declared panel member that was queried and returned no record passing the length and
alphabet filter has **depth 0**, not a missing depth. Its panel stays in the denominator and
fails every threshold.

*Basis:* one member is affected, *Legionella bozemanae* in the `legionella` panel, whose
records file exists and holds zero records. Operationally this is the situation the tool must
handle — a neighbour with no usable reference — and it is exactly when the tool must abstain.
Recording it as missing removes a real failure mode from the denominator. Phase-2 development
frame fractions at 5 / 12 / 20 / 60 therefore read **83.9 / 64.5 / 45.2 / 32.3%** (n = 31), not
86.7 / 66.7 / 46.7 / 33.3% (n = 30). Both are in `results/panel_coverage_summary.md`.

## D25 — Q3, rank strata in the development frame, 19 November 2026

The headline fraction for any frame is computed on **species-rank panels only**. Subspecies
panels are reported beside it, never pooled into it, and never dropped.

*Basis:* `phase2_pilot/blocks_definition.py` rule 5 states that species-level and
subspecies-level questions are separate strata and the subspecies block "must never be pooled
with the species-level blocks in a headline estimate". A1.1's "exclude no panel" rule forbids
dropping data, not separating strata, so both instructions are satisfied by reporting both.
Development-frame headline becomes **86.2 / 69.0 / 48.3 / 34.5%** on 29 species-rank panels
with a defined minimum. The locked-test frame is unaffected: all 22 panels are species-rank.

## D26 — Q6, the unit of "fraction of panels confidently resolvable", 19 November 2026

It means the **fraction of blocks for which at least one assay receives a confident
`resolvable` verdict**, reported per depth.

*Basis:* the quantity exists to say how often the tool is useful to a user, and a user needs
one workable assay, not four. D8 already makes the output a tie-set across assays rather than a
per-assay verdict, so the per-user unit is the block. At full depth the three candidate
readings were 66.2% of (block, span) pairs, 60.0% of blocks at all spans, and **85.0% of blocks
at any span**. The 30% threshold in implementation plan §1.4 is judged against the last of
these.

## D27 — Q8, the statistic K1's threshold applies to, 19 November 2026

K1's "out-of-sample coverage ≥ 0.93" is the **median across folds or splits**. The **worst fold
or split is printed beside it in every report**, and no coverage figure may appear without it.

*Basis:* A1.3's prompt already specified the median, so the median is the established
convention. The worst-case requirement follows D5's existing pattern — B2's exact-match score
printed adjacent to every headline accuracy — applied to the same risk: a headline that looks
better than the cases it will meet. Both A1.3 and A1.4 have strongly left-skewed coverage
distributions, so the pairing is not optional.

## D28 — K1 outcome, 19 November 2026

**K1 is satisfied.** A calibrated one-sided lower bound exists. The statistical contribution
stands and the limit-result branch is not taken.

*Evidence, on D27's reading:*

| result | median | worst fold or split |
| --- | ---: | ---: |
| A1.3, depth-keyed one-sided bound, 1,000 splits | **0.9507** | 0.6803 |
| A1.4 route (c), one-sided lower, 20 LOBO folds | **0.9975** | 0.5725 |

*Qualification carried with the claim, and not separable from it:* A1.4's median is produced
largely by folds that cannot fail. Ten of its twenty folds cover at exactly 1.0000, and nine of
those are blocks whose bias is identically zero because their ceiling is 1.0 and subsampling
cannot create a collision. Its four worst folds are all blocks whose truth is not resolvable.
The bound is therefore demonstrated on a population containing a large easy stratum, and any
claim must say so. See D30 for the mixture structure this reflects.

## D29 — Q5a and Q5b, the abstention rule's keying statistic, 19 November 2026

The keying statistic is **`min_depth`**, selected on out-of-sample performance on held-out
panels. The selection is **provisional** and is frozen at the **end of Stage 6**, before Stage 7,
not at Stage 5.2.

*Basis for min_depth:* the rule is applied to panels the tool has never seen, so the criterion
that matches the deployment unit is performance on held-out panels. On that criterion
`min_depth` wins on both measures — held-out log-loss 0.4883 against 0.6123 and held-out AUC
0.7735 against 0.6178, better in 69.0% of 200 splits. In-sample AIC favours `mean_depth` by
768.6 units, which is consistent with `mean_depth` carrying panel-specific reference depth: it
correlates 0.580 with the thinned species' full depth and ranges from 6.25 to 142.75 across
panels, so it fits inside known panels and does not transfer.

*Basis for deferring the freeze:* the modelling set holds 8 panels, with wrong-call rates from
0.0018 to 0.5704 and a panel random-effect SD of 1.82 to 3.59 in log-odds. Eight heterogeneous
clusters is too thin a basis for a frozen rule. Stage 5.2 requires the freeze "before any
locked evaluation", which Stage 7 begins, so freezing at the end of Stage 6 honours that
wording and uses the curated panels. **Stage 5 still writes `FROZEN_RULES.md`**, with the
keying statistic marked provisional and the freeze date set at Stage 6's exit.

## D30 — Q7 closed. The dispersion model is a mixture, 19 November 2026

A1.4's specified model is **not fittable and does not need to be**. Routes (a) and (d) are not
pursued.

*Evidence.* Route (c) ran and is reported in `results/hier_coverage.md`. Route (b) ran and is
reported in `results/a1_4_route_b.md`. Regrouping to the (block, span) pair raises the groups
from 20 to 80 but raises the share with zero dispersion from 9 of 20 to **43 of 80**, so the
fit still fails. Excluding those 43, the model converges cleanly on 37 groups with finite
standard errors and a log-sigma random-effect SD of **0.8426**, against a noise floor near
0.07.

*What that establishes.* The population is a mixture of two kinds of (block, span) pair.
Degenerate pairs, 43 of 80, share no haplotype, so the ceiling is 1.0, subsampling cannot
create a collision, the bias is identically zero and the estimate is exactly right with no
interval needed. Non-degenerate pairs, 37 of 80, have real, group-specific dispersion that is
estimable. One model spanning both cannot exist, because a normal random effect cannot cover a
point mass at zero.

*Consequence for the deliverable.* The uncertainty object is a mixture: certainty on degenerate
pairs, and the route (c) interval on the rest. This is a Stage 1 finding in its own right and
belongs in `STAGE1_FINDINGS.md`, not a failed activity.

## D31 — D9 descent dates, 19 November 2026

Dates attached to the de-scoping ladder, derived from the implementation plan's own durations
with Stage 2 starting 19 November 2026. Adjust if the schedule moves; do not remove.

| ladder item | descends if not begun by |
| --- | --- |
| Tier 2 — empirical Tier 1/Tier 2 data, the mock-community hunt | **21 January 2027** (Stage 5 exit). It gates K3, so it cannot wait for Stage 6 |
| Tier 2 — B6 Qscore comparison | **18 February 2027** (Stage 6 midpoint) |
| Tier 2 — the one frozen reference encoder arm | **18 February 2027** |
| Tier 2 — wider simulation grid | **18 February 2027** |
| Tier 3 — wet lab, Shiny, further encoders, full factorial grid | already deferred; no date, they do not re-enter without a new decision |
| Tier 1 — the defensible core | cannot descend |

Reference schedule: Stage 2 to 10 Dec 2026, Stage 3 to 24 Dec, Stage 4 to 7 Jan 2027, Stage 5
to 21 Jan, Stage 6 to 18 Feb at four weeks or 18 Mar at eight, Stage 7 to 1 Apr, Stage 8 to
29 Apr 2027. A1.7's own date of 10 December 2026 is set by D20 and is unchanged.

## D32 — Correction to the figures quoted in D25, 19 November 2026

D25's rule stands unchanged: the headline is computed on species-rank panels only. The
**figures quoted inside D25 are wrong** and are corrected here.

D25 quoted 86.2 / 69.0 / 48.3 / 34.5% on 29 panels. Those were computed under the pre-D24
reading, in which the `legionella` panel was excluded for having a member with no records.
D24 now counts that member as depth 0, and `legionella` is species-rank, so it belongs in the
species-rank denominator and fails every threshold.

**Correct development-frame headline, D24 and D25 applied together:**

| | ≥5 | ≥12 | ≥20 | ≥60 |
| --- | ---: | ---: | ---: | ---: |
| species-rank panels, n = 30 | **83.3%** | **66.7%** | **46.7%** | **33.3%** |

Both earlier numbers are left on the record rather than overwritten: 86.7 / 66.7 / 46.7 / 33.3
on 30 panels was all ranks pooled with the NA excluded, and 86.2 / 69.0 / 48.3 / 34.5 on 29 was
species-rank with the NA excluded. The locked-test frame is unaffected by both decisions: all
22 of its panels are species-rank and none has a member without records, so 86.4 / 63.6 / 50.0
/ 18.2% stands, as does 90.0 / 70.0 / 55.0 / 20.0% on the 20 grid panels.

*Why this is recorded rather than edited in place:* D25 was written and D24 applied in the same
sitting, and the interaction was not checked. The file's own rule is that a decision is never
edited in place, so the correction is a numbered entry.

## D33 — A1.7 outcome. Copy-aware analysis is retained, 19 November 2026

**A1.7 has run, 21 days before D20's 10 December date. Copy-aware analysis does not descend to
Tier 2 of the D9 ladder.**

*The measurement D20 required.* The effective multiplier of full copy sets over one sequence
per organism is **2.00×**, measured, not assumed. The equivalent abstention threshold in the
complete-genome tier is therefore **6.2 organisms**, against 12.4 in the 16S-deposit tier the
error curve was fitted on. This is not a new tolerance: D13's 10% stands unchanged and this is
the depth that same tolerance implies in a different information regime.

*Why the multiplier landed at the bottom of the anticipated range.* A genome carries a median
of 3.95 16S copies but only **1.42 distinct sequences**. Copies collapse to 47% as many
distinct sequences, so the raw copy count that motivated the 5–7× end of the range overstates
the information by about half before any statistical argument.

*Consequence for the figure that prompted D20.* Complete-genome coverage read at the correct
threshold is **57.4%** of species at ≥7 or **62.8%** at ≥6, against the 39.4% quoted at ≥12.
The pessimism D20 suspected is confirmed, though the corrected figure still falls short of the
85.1% of the 16S-deposit tier.

*What was not done, and travels with the claim.* D20 asked for the error curve to be refitted
on the complete-genome tier. What was refitted is the **haplotype-discovery curve that drives
the error**, because the complete-genome tier carries no resolvability outcome to regress
against — those outcomes exist only for the gLM blocks, on 16S deposits. The multiplier is an
information-equivalence measurement, not a direct error refit. A direct refit requires
resolvability outcomes computed on complete-genome panels, which is Stage 3 and Stage 6 work.
Any statement of the 6.2 threshold carries this qualification.

*Evidence:* `results/a1_7_findings.md`, `results/genome_16s_copies.csv` (6,157 copies from
1,368 assemblies across 93 species, zero fetch errors), `results/a1_7_multiplier_curve.csv`.

## D34 — Habitat neighbour membership, 23 November 2026

Resolves `OPEN_QUESTIONS.md` Q9(a). Written by the agent at the project lead's instruction
("go with 25% union across surveys, write D34").

**A species belongs to a habitat's candidate neighbour set when it is detected in at least
25% of samples in at least one declared survey of that habitat.** The set is the **union
across all declared surveys for that habitat**, not the intersection and not a single survey's
list.

**Prevalence means detection at all**, not detection above a minimum relative abundance. The
abundance-conditioned definition is closer to what a practitioner means by "present", but it
requires a second threshold that surveys report inconsistently, so it cannot be computed
uniformly across sources.

**Sensitivity analysis: 10%.** Every habitat panel is also built at a 10% cut and both are
reported. A resolvability claim that holds at 25% but not at 10% is reported as such.

**No same-genus restriction.** Congeners are the usual confusers but not the only ones, and
including a non-congener that does not collide costs nothing while excluding one that does
invalidates the answer.

*Basis for the union rather than a single survey.* Adding a species to a neighbour set can
only make resolution look harder, never easier, so the union is the conservative direction.
A single survey reflects one cohort, one region and one laboratory's detection floor, and
quoting it as the habitat's species list invites the question of why that survey. The union,
with each row carrying its own source, answers it.

*Basis for 25%.* **This figure is a judgement, not a derived quantity, and is recorded as
such.** Unlike D13's 10% error tolerance, which traces to a measured five-depth curve, no
curve exists here. At a 10% cut the lists lengthen with transient taxa and resolvability falls
for reasons of sampling rather than biology; at 50% only dominant organisms survive and the
uncommon congeners that cause real confusion are missed. 25% is where a species is common
enough to be a genuine concern. The 10% sensitivity analysis exists precisely because the
value is a judgement.

*Reporting duty.* Every habitat panel states its cut, its prevalence definition, and every
survey contributing a member, per D19 and the per-row provenance the code requires.

*Still open:* Q9(b), the survey sources themselves. No survey data exists on disk. The sources
must be named before collection, not selected afterwards from whatever produced a convenient
panel. That collection is a separate activity and this decision does not authorise it.

## D35 — Habitat survey sources, 23 November 2026

Resolves `OPEN_QUESTIONS.md` Q9(b). Written by the agent at the project lead's instruction
("go ahead"). Every source below was verified by search on 23 November 2026, and
curatedMetagenomicData was tested on this machine rather than taken from a description.

**Five declared habitats, not six.** The implementation plan permits four to six.

| habitat | source | samples |
| --- | --- | ---: |
| adult gut | curatedMetagenomicData, stool, `age_category` adult or senior | 15,580 |
| infant gut | curatedMetagenomicData, stool, `age_category` newborn or child | 4,008 across 28 studies |
| oral | curatedMetagenomicData, oral cavity | 857 across 9 studies |
| skin | curatedMetagenomicData, skin | 504 across 6 studies |
| vaginal | **Ravel et al. 2011**, *PNAS*, 396 asymptomatic North American women | 396 |

curatedMetagenomicData: Pasolli et al. 2017, *Nature Methods* 14(11):1023–1024,
DOI 10.1038/nmeth.4468. Version 3.20.0, 22,588 samples across 93 studies.

**Soil and rhizosphere is dropped from v1.** Its best source, Delgado-Baquerizo et al. 2018,
*Science* 359(6373):320–325, DOI 10.1126/science.aap9516, reports the **dominant** taxa —
about 2% of taxa accounting for half of soil communities. That is a dominance measure, and
D34 requires a detection-prevalence measure. The two are different quantities and one does
not convert into the other. Admitting soil would also put one habitat on a different pipeline
and a different definition of "present" while the other five share one.

*The cost of dropping it, recorded rather than minimised:* one of the three papers the Stage 8
claim corrects concerns plant-associated bacteria, which is soil's territory, so the
correction can no longer speak to that paper directly, only to the general pattern. Of the
three prior-art habitats, the declared set covers only vaginal; the respiratory data in
curatedMetagenomicData is 93 nasal samples and too thin to add. This is accepted in preference
to a habitat built on a measurement the rule was not written for.

**Vaginal departs from the primary pipeline deliberately.** curatedMetagenomicData holds only
96 vaginal samples across 3 studies, two-thirds of them from one source, against Ravel's 396
women. The departure is recorded on the habitat file and its prevalence definition stated
separately, as `habitats_load()` requires.

## D36 — Two consequences of the source choice, 23 November 2026

**(a) Eukaryotes are excluded from every habitat panel.** The source tables include fungi —
*Malassezia restricta* and *M. globosa* appear in the skin list at 0.835 and 0.649 prevalence.
Regioneer is a 16S instrument and 16S does not amplify fungi, so a panel containing them would
ask the tool to resolve organisms its assay cannot observe. Only bacteria and archaea enter a
neighbour panel. The count removed is recorded per habitat.

**(b) The prevalence definition names its pipeline.** D34 says prevalence means detection at
all. Made concrete: for the four curatedMetagenomicData habitats it is a **non-zero MetaPhlAn
relative abundance in that sample**, and the MetaPhlAn version is recorded. For vaginal it is
whatever Ravel 2011 reports, stated separately on that habitat's file. "Detected" without a
named pipeline is not reproducible and is not sufficient.

*Not decided here:* whether to cap panel size. A 25% cut on the 291-sample skin study selects
**42 species**, which is a wide panel and will depress resolvability for reasons of panel
width rather than biology. `panels_suggest()` accepts a cap and records what it drops. A cap
is a threshold and remains open.

## D37 — Panel size, 24 November 2026

**Primary panel size is one target plus 7 neighbours.** Resolvability and coverage are
reported against k as a **sensitivity curve**, so the dependence on k is visible rather than
hidden inside a choice.

**Declared before the coverage figures at k = 7 were computed.** This ordering is the point of
the entry.

*Basis.* Coverage is the fraction of panels in which **every** member clears the depth
threshold, so it falls steeply as members are added. At a per-species pass rate of 0.86 and
independent members, panel coverage is 0.41 at k = 5, 0.30 at k = 7, 0.19 at k = 10, 0.04 at
k = 20 and effectively 0 at k = 50. At the 112 neighbours the uncapped rule produced, nothing
passes at any plausible per-species rate.

**The A1.5 coverage figures of 6.6% to 76.5% were therefore measuring panel construction, not
reference coverage, and are superseded.** k = 7 matches the 5–10 range used in the earlier
panel-coverage work and matches how assays are designed in practice.

*Note on the arithmetic:* the independence calculation above overstates the decline. A1.1
measured species coverage 85.1% against panel coverage 70.0% on 4–5 member panels, where
independence predicts about 45%. Member depths are positively correlated. The direction holds;
the magnitude is milder.

## D38 — How a neighbour panel is constructed, 24 November 2026

Supersedes D34's membership clause as a construction rule. A panel's neighbours are:

1. **Congeners present in the habitat** above the D34 prevalence cut, and
2. **Non-congeners present in the habitat within a declared taxonomic distance** of the target.

**Both criteria use taxonomy and habitat prevalence only. No sequence comparison enters panel
construction.**

*Basis, and what is explicitly excluded.* An earlier agent proposal added "any species shown
to share a sequence with the target". That is rejected. It uses the collision calculation to
build the panel the collision calculation is then evaluated on, which depresses resolvability
by construction. It is also impossible for a user prospectively: not knowing what collides is
why they consult the tool. **Collision-based selection is a legitimate output and an
illegitimate input.** The sensitivity report — which unlisted congeners in your habitat would
collide at your chosen assay — stays exactly where it belongs, as an output to the user.

*Still to declare:* the taxonomic distance in clause 2. Genus is clause 1. Clause 2 needs a
named rank or distance measure and a taxonomy source. Until it is declared, panels are built
on clause 1 alone and the output says so.

## D39 — K2 is evaluated per habitat, 24 November 2026

**K2's 30% applies to each declared habitat separately.** Regioneer is a service in habitats
where coverage clears the threshold and a declared refusal in habitats where it does not.

*Basis.* The observed spread was 6.6% to 76.5%, a twelve-fold range. That is a systematic
habitat effect, not one number with noise around it, and collapsing it into a single figure is
the aggregation error this project has made four times. Each single-number alternative fails on
its own terms: the mean weights a habitat by existing rather than by serving anyone, and no
user ever experiences it; pooling weights by how many panels happened to be built, which here
made the pooled figure 53.5% oral; the worst case lets one habitat veto the tool everywhere.
A user arrives with a target in one habitat, so the criterion applies in that habitat.

*The test that this is not motivated reasoning.* Reversed — three habitats at 6% and one at
77% — the same rule gives "the tool serves one habitat, and that is the paper". The rule does
not bend to the result.

*Two conditions, both binding.*

1. **The in-scope habitats are declared before coverage is recomputed.** They are: adult gut,
   infant gut, oral, skin, vaginal. Five. No habitat is added or removed after the numbers
   are seen.
2. **In a below-threshold habitat the tool refuses by default**, rather than answering quietly
   with a caveat.

*This is a strengthening result, not a retreat.* The central claim is that region advice does
not transport across habitats. Reference coverage not transporting either is the same
phenomenon in a second dimension.

*Reporting duty.* Every coverage figure names its habitat. Which habitat sits at the bottom
changes the interpretation: a low figure in soil or rhizosphere would be expected and
explicable, while a low figure in a clinical niche is a materially worse finding.

## D40 — The vaginal habitat is retained, 24 November 2026

Resolves `OPEN_QUESTIONS.md` Q10. **Vaginal stays in scope.**

*The agent's recommendation to drop it was wrong and is recorded as such.* It rested on "96
samples is thin" without separating two different meanings of thin, and without checking
either:

- **Reference coverage: vaginal is the best of all five habitats**, 100% of its species at
  depth 12 on the deposit tier. *L. crispatus* has 467 16S deposits, *L. gasseri* 539,
  *G. vaginalis* 114. Nothing about its reference data is thin.
- **Community survey depth:** 96 samples gives a standard error of 0.051 on a prevalence near
  0.5, so a 95% interval of roughly ±0.10. Adequate to name who is present in a habitat with
  six dominant species.

*Dropping a habitat because its numbers look poor is selecting on the outcome*, which is what
D19 exists to prevent.

*It also carries weight for the central claim.* Vaginal is the niche holding the literature's
contradicting result — V4 reported best there, against V1–V3 for plant-associated and V1–V2
for respiratory. Removing it would remove the clearest case of advice failing to transport.

*The community-state-type structure recorded in Q10 stands as a finding*, not as a reason to
drop: it is a construct-validity question about what a single vaginal panel represents, and is
separate from reference depth.

## D41 — Rounding convention for depth thresholds, 24 November 2026

**A panel member meets a threshold of t organisms when its depth is at least ⌈t⌉.**

| threshold | tier | predicate |
| --- | --- | --- |
| 12.4 (D13) | 16S deposits | depth **≥ 13** |
| 6.2 (D33) | complete genomes | depth **≥ 7** |

*Basis, and why this is not a matter of taste.* The requirement is 6.2 organisms. A species
with 6 is below the requirement and fails it. Admitting depth-6 members means admitting
members whose expected error exceeds the 10% tolerance D13 declared. Permissive rounding
therefore does not merely inflate coverage — it breaks D13's guarantee. Ceiling is the only
convention consistent with a tolerance that was declared blind to the coverage it implies.

*What changed on recomputation, recorded in full.*

The deposit-tier K2 table had been run at ≥12 rather than ≥13. Recomputed at ≥13, **every
figure is unchanged** — adult gut 40.5%, infant gut 76.5%, oral 14.6%, skin 57.1%, vaginal
100.0% — because no panel minimum falls at exactly 12. **No K2 verdict moves.** The headline
table stands as reported.

The complete-genome tier does change. Adult gut falls from 28.4% at ≥6 to **10.8%** at ≥7.
The other four habitats are unchanged. Every complete-genome figure previously reported at ≥6
is superseded by the ≥7 column.

*Procedural note:* this was checked before the oral rebuild was scoped, on the reasoning that
a days-long rebuild should not be scoped against a verdict that might move. It did not move,
and the check cost ten minutes.

## D42 — K1 rests on A1.3 alone. Amends D28's evidence table, 24 November 2026

D28 tabulates A1.3 and A1.4 route (c) side by side, which reads as two independent lines of
support for K1. **It is one.**

A1.4 route (c) measured coverage of a predictive interval on the estimation bias. In the nine
zero-dispersion blocks that bias is identically zero, because a panel whose members share no
haplotype has a ceiling of 1.0 and subsampling cannot create a collision. Any interval
containing zero covers those cases trivially. Ten of its twenty folds cover at exactly 1.0000.
**Its 0.9975 is not independent evidence and must not be cited beside A1.3's figure as
corroboration.**

**K1 rests on A1.3, and A1.3 carries it cleanly.** Median out-of-sample one-sided coverage
**0.9507 against a nominal 0.95** is essentially exact calibration, not a narrow pass over the
0.93 bar. Worst split 0.6803, reported beside it per D27.

*Scope consequence, stated so the deliverable is not mis-described.* **Regioneer ships a
calibrated one-sided lower bound**, not a point estimate with a depth-keyed refusal. The
statistical contribution survives and the limit-result branch is not taken. The deliverable is
a calibrated instrument with a refusal rule; reference coverage is a reported limit on where
that instrument can be applied, not the headline finding. An earlier agent recommendation to
lead with the coverage limit is withdrawn.

## D43 — Tier × habitat applicability, 24 November 2026

**K2's 30% bar applies per tier as well as per habitat.** D39 split it once, by habitat. This
splits it again, by reference tier. Stating it rather than inheriting it: K2 was written for a
single number and has now been divided twice, so each division is on the record.

*Why the split is forced rather than chosen.* The two analyses run on different tiers. The
haplotype calculation runs on 16S deposits; the copy-aware calculation requires complete
genomes, because copy sets exist only in assembled genomes. A single coverage verdict per
habitat would assert that both analyses are available wherever either is.

### The matrix

Panel coverage at k = 7, under D41's ceiling convention.

| habitat | deposits ≥13 | haplotype | complete genomes ≥7 | copy-aware |
| --- | ---: | --- | ---: | --- |
| vaginal | 100.0% | service | 100.0% | service, **on one species** |
| infant gut | 76.5% | service | 76.5% | service |
| skin | 57.1% | service | **32.1%** | service, **marginal** |
| adult gut | 40.5% | service | **10.8%** | **unavailable** |
| oral | **14.6%** | **unavailable** | **0.0%** | **unavailable** |

Two cells carry qualifications that travel with them wherever the figure appears:

- **Vaginal's 100% is one binary outcome**, not an estimate. Every panel contains
  *L. jensenii* at 9 complete genomes; 9 clears ⌈6.2⌉ = 7, so all four panels pass. One
  species' depth determines the cell.
- **Skin's 32.1% is 2.1 points above the bar.** It is a pass, and it is marginal enough that
  it should not be quoted without the margin.

### Consequence for copy-aware analysis

D20 retained copy-aware analysis pending A1.7. **A1.7 has delivered**, measuring the
multiplier at 2.00×, so the open question is no longer whether to keep it but where it
applies. The answer is a **narrower domain than the tool's**: supportable in infant gut,
marginally in skin, nominally in vaginal on a single species, and unavailable in adult gut and
oral.

The instrument and its copy-aware sub-analysis therefore have different footprints, and no
output may imply otherwise.

### Success criterion for the oral rebuild

The rebuild on a habitat-specific oral reference source **can move only the deposit-tier
verdict**. This is measured, not assumed:

- 67 of oral's 158 species have **zero** complete genomes; the median is 1 and the upper
  quartile 3.
- Only 13.9% of species already reach 7.
- **Zero of 137 panels** have a minimum at or above 7. Panel minima: median 0, upper quartile 1.

Clearing 30% of panels would require adding roughly six complete genomes to each of about 136
species. That is not what linking a reference database to existing genomes achieves; it is
what years of further sequencing achieves. **Copy-aware analysis remains unavailable for oral
whatever the rebuild returns**, and the rebuild's target is the deposit tier alone: 14.6%
against the 30% bar, with 24.0% established as the lower bound from excluding un-nameable
entries.

## D44 — Taxonomy versions, both sources, 24 November 2026

Resolves `OPEN_QUESTIONS.md` Q13. **Congener membership stays the criterion** — it is
sequence-independent and it is how users think about confusers. What is added is a version
declaration that binds **both** sources, because the pipeline has two taxonomies with
independent versions and a declaration binding one does not bind.

| source | what it versions | declared version |
| --- | --- | --- |
| prevalence and habitat membership | which species exist and how often | **MetaPhlAn, as shipped in curatedMetagenomicData 3.20.0** |
| reference depth and panel construction | how much reference data each has | **NCBI taxonomy as retrieved 24 Nov 2026**, with eHOMD v4.2 for oral |

**Both are named on every habitat file and every coverage figure.** A quantity carrying one
version may not be compared with a quantity carrying the other without the reconciliation in
D45.

**A synonym crosswalk is maintained** so a user typing *Prevotella melaninogenica* resolves to
*Segatella* whichever naming they know. The crosswalk is for user input; it does not reconcile
the two sources, which D45 does.

**The alternative naming is reported as sensitivity.** For oral, panels built on MetaPhlAn
genera give 5.8% and on eHOMD genera 8.0% at the complete-genome tier, on identical reference
counts. That pair is the first sensitivity datum and the analysis already exists.

## D45 — Analysis unit when the prevalence source cannot resolve a species, 24 November 2026

**The analysis unit is the coarsest unit the prevalence source can resolve, and reference
depth is computed on that same unit as the union of its members.**

*The case that forced it.* The profiler cannot call *L. mulieris*; it carries the *gasseri*
split but not the *jensenii* split. So *L. jensenii*'s prevalence of 0.458 is measured
pre-split while its reference depth of 9 was counted post-split. Two numbers about one row
from different taxonomy versions.

*The operation.* *jensenii* and *mulieris* are **one unit** for this analysis. Prevalence 0.458
describes the lumped unit; depth becomes **9 + 3 = 12** on the same lumped unit. Both numbers
then describe the same object.

*Three merits.* It removes a latent flip — the verdict no longer rests on 9 against a bar of 7
but on 12 with margin, so a profiler update cannot take vaginal from 100% to 0%. It is
biologically honest: the profiler cannot separate them because they are near-identical, which
is the same condition under which a 16S assay cannot either. And it makes the tool say the
right thing, because "cannot distinguish X from Y" is the abstention machinery working rather
than a gap in it.

*The caveat, measured rather than asserted.* The depth threshold was calibrated on
species-level units, so applying it to a lumped unit is an extrapolation if the lumped unit
carries more haplotype diversity than its larger member. Measured on 43 anchored 16S sequences
in a 700 nt window: **jensenii carries 14 distinct haplotypes, mulieris 2, the union 15, and
one of mulieris's two is shared with jensenii.** Lumping adds **one** haplotype to fourteen.
The extrapolation is real and small, and the shared haplotype is direct evidence for the
biological argument above. This measurement travels with the lumped unit wherever it is used.

## D46 — Congener membership is the union over declared taxonomy versions, 24 November 2026

**An organism is a congener of the target if it is one under either the current or the prior
circumscription.**

*Basis.* A genus split removes a true confuser from a panel by a nomenclatural act.
*Phocaeicola vulgatus* was *Bacteroides vulgatus*; it is a close relative of the *Bacteroides*
species it no longer shares a genus with, and under current naming alone it leaves their
panels. Coverage rises, resolvability looks better, and no biology changed. The union **can
only add confusers, never remove them**, so it cannot inflate coverage — the conservative
default for an instrument whose value is refusing to over-promise. It restores *Phocaeicola*
to *Bacteroides* panels by construction rather than by special case.

*Measured effect at k = 7, deposit tier:*

| habitat | current naming | union | shift | panels |
| --- | ---: | ---: | ---: | --- |
| adult gut | 40.5% | **39.5%** | −1.1 | 74 → 76 |
| oral | 14.6% | **14.5%** | −0.1 | 137 → 138 |
| infant gut, skin, vaginal | unchanged | — | 0 | unchanged |

Conservative in direction, as predicted, and small in magnitude. **No K2 verdict moves.**

## D47 — A fourth standing check, amending D11, 24 November 2026

D11 declared three standing checks: unit, leakage, frame. **A fourth is added:**

> **4. Version check.** Every quantity states its taxonomy version, and no two quantities about
> the same organism may come from different versions.

*Basis.* Three of this project's binding errors were unit-of-analysis mismatches, which is why
D11 exists. The *L. jensenii* case is the first **version** mismatch, and it has the same
signature: two numbers describing the same object, computed under different schemes, compared
as though they described the same thing. The unit check had no version analogue, which is
exactly why it got through. D23's pre-dispatch check extends to this fourth check as it does
to the first three.

## D48 — Decomposing a taxonomy-driven change in coverage, 24 November 2026

Where a coverage figure changes after a taxonomy revision, the change is **decomposed into a
membership effect and a depth effect** and both are reported in the methods. A reader who
notices that a genus split improved the numbers will assume the worse explanation unless the
decomposition is already given.

*Oral, complete-genome tier at ≥7:*

| | old depths | eHOMD depths |
| --- | ---: | ---: |
| MetaPhlAn naming | 0.0% | 5.8% |
| eHOMD naming | 0.0% | **8.0%** |

**Membership effect alone: +0.0 points. Depth effect alone: +5.8 points.** The remaining 2.2
points is interaction — the renaming helps only once the depths improve. **Oral's gain is
reference improvement, not panel shrinkage**, and that is now established rather than assumed.

## D49 — The refusal rule has two depth fields, 24 November 2026

**Target depth and minimum neighbour depth are separate fields in the frozen table.** Both are
set to **13**, D13's existing panel-level threshold.

*Why two fields.* Thinning the target is far more damaging than thinning a neighbour, measured
at both ends: a 4× ratio of wrong-call rates at fixed depth 2 (0.4537 against 0.1198), and a
large ratio of the depths required to reach tolerance. A single minimum scores a thin-target
panel identically to a deep-target panel with one thin neighbour, and they are not alike. The
structure was predicted before it was measured and confirmed more strongly than the figure
that motivated it.

*Why both fields sit at 13 rather than at derived values.* **Neither value is derivable from
the evidence in hand, and the reason is not that the measurement failed but that it succeeded
and showed the form to be wrong.**

- The **neighbour** per-pair crossing is 2.74, but a seven-member panel has seven chances to
  hide a collision and converting per-pair to per-panel needs an aggregation that is not
  calibrated. 13 is stricter than the per-pair evidence supports, so no guarantee is violated.
- The **target** crossing measured 72 on the pooled cohort, but per block it ranges **5 to 125
  with a median of 15** (`results/target_threshold_checks.md`). 72 is the mean of a 25-fold
  spread sitting nowhere near its own median, and it failed independent corroboration against
  the frequency spectrum.

**Recorded verbatim, because it is the finding rather than a hedge: the data does not say 13
is wrong and 72 right, it says both fixed values are the wrong form.**

*What declining to adopt does not mean.* It is not a choice to preserve verdicts. Had the
evidence supported 72, keeping 13 would have falsified the 10% guarantee on every service
verdict, not only adult gut's. The evidence does not support it.

## D50 — Required reference depth does not transport across taxa, 24 November 2026

**A finding, recorded as such.** The reference depth a panel requires to reach the declared
tolerance varies **25-fold across taxa**, and it tracks a measurable property of the taxon
rather than anything about sampling effort.

| block | depth required | median target-side collision frequency |
| --- | ---: | ---: |
| brucella_ochrobactrum | 5 | 0.386 |
| proteus_morganellaceae | 8 | 0.902 |
| streptomyces | 27 | 0.015 |
| rhizobium_agrobacterium | 115 | 0.008 |

**Correlation between required depth and how well-sampled the species is: r = −0.19.** The
obvious explanation — that better-studied organisms have longer rare-variant tails and so need
more depth — is ruled out by measurement, which is what makes the finding land.

*Why it belongs in the paper.* Published region advice does not transport across habitats.
Panel definition does not transport across taxonomy versions (D44). **Required reference depth
does not transport across taxa.** Three dimensions of one thesis, and this is the most
mechanistic of them, because the quantity it tracks is measurable in advance.

*A functional form was not fitted.* Log-log correlation against collision frequency is −0.90,
but the slope is −0.54 rather than the −1 a 1/f relation predicts, the relation is
non-monotone, and fitted predictions miss badly. **Four points cannot carry a functional
form.**

## D51 — Adult gut's verdict is indeterminate, 24 November 2026

**Four of five habitat verdicts are robust across the entire plausible range of the target
threshold, 13 to 200. One is not.**

| habitat | behaviour across T = 13 to 200 | verdict |
| --- | --- | --- |
| oral | below 30% at every value | **refuse** |
| infant gut | above 30% at every value | **service** |
| skin | above 30% at every value | **service** |
| vaginal | above 30% at every value | **service** |
| **adult gut** | crosses 30% at **T = 24** | **indeterminate** |

Adult gut's crossing at 24 sits inside the measured range of required depths (5 to 125) and
near its median (15). It is therefore **not assigned by this decision**. It is reported as
indeterminate, with its crossing of 24 and the measured range beside it, wherever its coverage
appears.

*This is a stronger position than before the checks ran*, not a weaker one. Four verdicts that
appeared to rest on a provisional parameter are now shown not to depend on it at all.

## D52 — The unseen-mass estimator passes its gate test and is authorised for development, 24 November 2026

The ceiling turns at 0.99, so the verdict depends on collision **deficit against a 0.01
tolerance**, not on a count of hidden collisions. Modelling it that way reproduces the
per-block crossings — 5, 5, 25 and 120 against observed 5, 8, 27 and 115, three of four within
one grid step. The counting models could not: they bracketed the observation at 10 and 194.

**The estimator rule** calls a panel resolvable only when observed deficit plus estimated
unseen deficit is below 0.01, with unseen mass estimated by Good-Turing on the target's
sampled haplotypes.

**It survives the triviality check** that A1.4 route (c) failed. At depth 50 it speaks on 66.2%
of panels against the naive rule's 73.7% and makes **no errors at all**, against the naive
rule's 3.9%. At depth 100 the figures are 71.0% and 0.0% against 74.4% and 1.5%.

**It is too conservative below depth 50**, giving up 66 points of coverage at depth 20 to save
5.3 points of error. The Good-Turing estimate is unstable when few haplotypes have been seen,
and that is the part requiring work.

*Why it dissolves the transport problem in D50:* the estimate is computed per panel from that
panel's own spectrum, so the 25-fold spread becomes the thing the rule reads rather than the
thing it must survive.

*Reconciliation with the earlier null, to be reported wherever either result appears.*
Good-Turing coverage did not predict block error at R² = 0.006. That tested a block-level
sequence-coverage statistic against a continuous error rate; this estimates the unseen mass of
**colliding** haplotypes against a declared deficit threshold. A statistic over all haplotypes
is diluted by the overwhelming majority that do not collide. The first being flat does not
forbid the second being sharp.

*Not established:* the estimator has not been applied to the habitat panels, which needs
per-panel 16S sequences that are Stage 3 work. Whether it resolves adult gut is therefore
untested, though a panel-specific rule never needs the fixed threshold whose absence makes
adult gut indeterminate.

---

## Not decided — see `OPEN_QUESTIONS.md`

- The abstention rule's keying statistic (`min_depth` vs `mean_depth`) — A1.2 has run and did
      not settle it. In-sample AIC favours mean_depth by 768.6 units; held-out panels favour
      min_depth (log-loss 0.4883 against 0.6123, AUC 0.7735 against 0.6178, better in 69.0% of
      splits). Open as Q5a. Whether 8 panels can support the freeze at all is Q5b.

## Resolved open questions

**Q1 — frame for activity A1.1.** Resolved 19 Nov 2026: run on **both** the 20 gLM grid blocks
and the 31 phase-2 development blocks, as two separately labelled tables. A1.1 produces a
species-to-panel coverage *conversion factor*, not a rate, and the locked-test objection does not
reach it — counting reference depth fits nothing and consumes no outcome information, and D17
bars those blocks from the evaluation set regardless. **Qualification:** confirm whether the
phase-2 blocks passed the same ≥10/≥5 screen. If they did, the difference between the two tables
measures sampling variation between block sets, **not** the screen effect, and must be labelled
a replication. The genuine unscreened comparison arrives only at A1.5.

**Q4 — A1.2's outcome and unit.** Resolved 19 Nov 2026 by D22. The modelling question and the
  reporting question need different outcomes, so none of the three listed options fitted alone.
  Option 1 at row level for modelling, option 3 at evaluation level for reporting, option 2
  excluded. The obstacle was the unit of analysis, not the quantity: option 3 is degenerate at
  cell level but varies with depth when pooled at evaluation level (0.0868 at depth 2 down to
  0.0429 at depth 20).
