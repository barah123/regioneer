# Open questions

Agent appends proposals here with the evidence for each option. **Only the user resolves an
entry**, by writing a numbered, dated decision into `DECISIONS.md`. The agent never resolves
its own entry and never proceeds past an unresolved one that its task depends on.

---

## Q1 — Which block set does A1.1 compute panel coverage on?

**Raised:** 18 November 2026, by the provenance query in `results/locked_test_provenance.md`.
**Blocks:** A1.1, and the frame label on A1.2–A1.4.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Choosing which sampling frame a
result is computed on" is on the never-decide list. It changes what the number means.

**Evidence.** The 20 blocks named in the A1.1 prompt are set-identical to gLM's locked test set
(`block_eligible` subset of 22; see `results/locked_test_provenance.md`). They also passed the
≥10-target / ≥5-neighbour isolate screen that `advice_dataset_provenance.md` §2.1 shows makes a
coverage table substantially report its own inclusion criterion. Three non-locked-test block
sets exist: phase-2 development (31 blocks), phase-7 hard panels (15), phase-2 pilot panels (2).

**Options.**

| | Option | Consequence |
| --- | --- | --- |
| a | Run A1.1 on the 20 grid blocks as the prompt specifies, labelled `gLM-screened locked-test blocks (n=20)`, never quoted as a rate | Preserves comparability with A1.2–A1.4, which are defined on this grid. Adds one more look at locked-test blocks. The number is an upper bound on coverage and is a development-frame measurement only |
| b | Run A1.1 on the 31 phase-2 development blocks instead | No locked-test exposure. But a different frame from the grid used by A1.2–A1.4, so `min_depth` from A1.1 and the depth statistics from A1.2 would not refer to the same panels |
| c | Run A1.1 on both, reported as two separate framed tables, no merging | Costs one extra query. Gives the development-frame number and the grid-matched number, and makes the selection effect visible by direct comparison |
| d | Defer A1.1 until Stage 4 habitat frames exist | Loses the half-day decision the implementation plan puts first; A1.5 is already gated this way |

**Agent's note, not a recommendation:** A1.2–A1.4 are defined as re-analyses of the grid and so
are fixed to frame (a) whatever is chosen here; only A1.1 has a genuine choice.

**Resolved:** 19 November 2026 by the user, in `decisions_pack_D13_D21.md` §1 — **option (c)**:
run A1.1 on both block sets, reported as two separately framed tables, no merging. Pending its
transcription into `DECISIONS.md` as a numbered entry.

**Agent follow-up required by that resolution, now completed:** confirm the screening status of
the phase-2 development blocks before the two frames are compared.

> **Answer: the screen is identical, by shared code, not by similar settings.**
> `phase4_locked_test/build_test.py:16` is `import build_blocks_full as bb`, and the locked-test
> builder applies `bb.MIN_TARGET_ISOLATES`, `bb.MIN_NEIGHBOUR_ISOLATES` and
> `bb.MIN_NEIGHBOUR_SPECIES` — the same constants defined at
> `phase2_pilot/build_blocks_full.py:24-26` (≥10 target isolates, ≥5 neighbour isolates, ≥2
> neighbour species with ≥5). The eligibility branches are the same four statuses in the same
> order.
>
> **Consequence, per §1's own instruction:** the (a) versus (b) difference measures sampling
> variation between two block sets drawn under one screen. It is **not** a bias estimate and
> must be labelled a replication in A1.1's output. The unscreened comparison arrives only at
> A1.5.

**Status:** RESOLVED (option c). A1.1 is unblocked by this entry and blocked only by D13.

---

## Q2 — Does a species that was queried and returned zero usable records have depth 0, or no observed depth?

**RESOLVED 19 November 2026 by D24** (written by the agent under explicit authorisation): a queried species returning no usable record has depth 0; the panel stays in the denominator and fails every threshold.

**Raised:** 18 November 2026, during A1.1.
**Blocks:** the headline fraction for the phase-2 development frame. Nothing else.
**Why it is a decision, not implementation:** it changes the denominator and therefore what the
fraction means. A1.1's own instruction says report a missing depth as `NA` and count it
separately; it does not say which of the two situations below counts as missing.

**Evidence.** One declared member in one panel is affected: *Legionella bozemanae* in the
`legionella` panel. Its records file
`phase2_pilot/raw_species/legionella__Legionella_bozemanae.json` **exists and contains zero
records**. So the species was queried and no record passed gLM's length and alphabet filter
(`fetch_blocks.py` keeps records of 1,200–1,800 nt over the alphabet ACGTN). Every other
declared member in both frames has records. No declared member anywhere lacks a file.

**Options.**

| | Option | Development-frame fractions at 5 / 12 / 20 / 60 |
| --- | --- | --- |
| a | No observed depth. Panel is `NA` and leaves the denominator (n = 30) | 86.7% / 66.7% / 46.7% / 33.3% |
| b | Depth 0, because the species was queried and the result was zero. Panel stays in (n = 31) and fails every threshold | 83.9% / 64.5% / 45.2% / 32.3% |

Both are in `results/panel_coverage_summary.md`. Option (a) is currently printed first because
it follows A1.1's `NA` instruction literally, not because it was chosen.

**Status:** RESOLVED. See the line under the heading.

---

## Q3 — Does the one subspecies-rank panel belong in the development frame's headline fraction?

**RESOLVED 19 November 2026 by D25** (written by the agent under explicit authorisation): headline on species-rank panels only, subspecies reported beside it and never pooled or dropped.

**Raised:** 18 November 2026, during A1.1.
**Blocks:** the headline fraction for the phase-2 development frame. Nothing else.
**Why it is a decision, not implementation:** two governing instructions conflict and choosing
between them changes which number is the headline.

**Evidence.** The development frame holds 30 species-rank panels and 1 subspecies-rank panel
(`bifidobacterium_longum_subsp`, target *Bifidobacterium longum* subsp. *infantis*).
`phase2_pilot/blocks_definition.py` rule 5 states that species-level and subspecies-level
questions are separate strata and that this block "must never be pooled with the species-level
blocks in a headline estimate". A1.1's forbidden list says "do not exclude any panel for any
reason". The locked-test frame is unaffected — all 22 of its panels are species-rank.

**Options.**

| | Option | Development-frame fractions at 5 / 12 / 20 / 60 |
| --- | --- | --- |
| a | Pool all panels, per A1.1's no-exclusion rule (n = 30 after Q2 option a) | 86.7% / 66.7% / 46.7% / 33.3% |
| b | Species-rank panels only as the headline, per rule 5, with the subspecies panel reported beside it (n = 29) | 86.2% / 69.0% / 48.3% / 34.5% |

Both are in `results/panel_coverage_summary.md`, and the CSV carries a `rank` column so either
can be recomputed.

**Status:** RESOLVED. See the line under the heading.

---

## Q4 — A1.2's specified outcome cannot answer A1.2's question. Which outcome replaces it?

**Raised:** 18 November 2026, during A1.2.
**Blocks:** the form of the abstention rule, which Stage 5.2 must freeze. A1.2 cannot settle it
as written.
**Why it is a decision, not implementation:** changing the outcome changes the estimand, which
`CLAUDE.md` puts on the never-decide list.

**The obstacle, verified not argued.** A1.2 asks for "the realised error rate among panels
called resolvable", regressed on `min_depth` and on `mean_depth`. In this design that outcome is
constant given the panel and span:

- Among all 24,156 rows called resolvable, `was_correct` equals `resolvable_full` — True on
  every row. This is forced: when a call is made, it is right exactly when the panel is truly
  resolvable.
- `resolvable_full` is a property of the (panel, span) pair, fixed before any thinning. So the
  cell error rate equals `1 - resolvable_full` in all 1,250 cells with a defined value; 0 cells
  disagree. Cell error rates are 0 or 1 and never in between.
- Of the 80 (panel, span) pairs, 53 are resolvable at full depth and 27 are not.

The outcome therefore carries no depth information by construction, and both models fit
nothing: in-sample R² 0.0000 for `min_depth` and 0.0027 for `mean_depth`; median out-of-sample
R² −0.0428 and −0.0985, both negative. The 3.3-unit AIC gap is a gap between two null fits.

**What does vary with depth.** Among the 11,800 evaluations whose truth is not resolvable, the
rate of a wrong `resolvable` call falls as the thinned species gets deeper: 0.1818 at depth 2,
0.1712 at 3, 0.1335 at 5, 0.1085 at 10, 0.0856 at 20. This is the ragged-design counterpart of
the original uniform grid's false-positive rates (0.205 at depth 2 down to 0.079 at depth 20).
It is a descriptive breakdown computed as evidence for this entry, not a fitted model.

**Options.**

| | Outcome to model | Note |
| --- | --- | --- |
| a | P(a wrong `resolvable` call) among evaluations whose truth is not resolvable | Varies with depth, as above. This is the conditional D13's 10% tolerance most naturally reads as |
| b | P(call resolvable **and** be wrong) over all evaluations | A joint rate over everything evaluated, so it mixes how often the tool speaks with how often it errs |
| c | Keep A1.2's outcome and record that it cannot distinguish the two statistics | Honest, but leaves Stage 5.2 with no basis for choosing the keying statistic |

A1.2's files report option (c) as run, because that is what the contract specified. Options (a)
and (b) have not been fitted — doing so before this entry is resolved would be choosing the
estimand.

**Resolved:** 19 November 2026 by **D22**. Neither listed option fitted alone: option 1 at row
level is the modelling estimand, option 3 at evaluation level is the reporting estimand, option
2 is excluded because the joint rate moves with the sampling frame. The obstacle was the unit
of analysis, not the quantity.

**Status:** RESOLVED by D22. Superseded in part by Q5, which the re-run raised.

---

## Q5 — In-sample and out-of-sample disagree on the keying statistic, and the modelling set holds only 8 panels

**RESOLVED 19 November 2026 by D29** (written by the agent under explicit authorisation): keying statistic is min_depth on the held-out criterion, selected provisionally and frozen at the end of Stage 6 rather than at Stage 5.2.

**Raised:** 19 November 2026, A1.2 re-run under D22.
**Blocks:** Stage 5.2's freeze of the abstention rule.
**Why these are decisions:** the first picks the criterion that settles the keying statistic;
the second is a judgement about whether 8 clusters support a generalisation claim. Both change
what the result means.

### Q5a — which criterion settles it

| criterion | favours | margin |
| --- | --- | --- |
| in-sample AIC, 28,600 rows | `mean_depth` | 768.6 AIC units (14158.6 against 14927.1) |
| held-out panels, log-loss, 200 splits | `min_depth` | median 0.4883 against 0.6123 |
| held-out panels, AUC, 200 splits | `min_depth` | median 0.7735 against 0.6178 |

`min_depth` is the better of the two in 69.0% of splits. In M3 both predictors stay significant
together (`mean_depth` −1.2049, `min_depth` −0.2495, standardised log-odds).

The abstention rule is applied to panels the tool has never seen, so the held-out criterion is
the one that matches the deployment unit. Stating that is not the same as choosing it, and the
choice is not made here.

### Q5b — 8 panels

Conditioning on truth-not-resolvable, which is D22's modelling estimand, drops the panel count
from 20 to 8; the other 12 have no non-resolvable span. The 10/10 split carried over from the
original A1.2 contract was therefore impossible and 4/4 was used, a forced deviation recorded
in `results/ragged_depth_k_models.md`. D22 itself specifies no split. Per-panel wrong-call rates run from 0.0018 to 0.5704 and
the panel random-effect SD is 1.82 to 3.59 in log-odds. Two panels carry most of the errors.

The open matter: whether a keying statistic may be frozen on 8 clusters at all, or whether that
freeze waits for Stage 6 curation to add non-resolvable panels. This is the same design-effect
question D14 already answers for the block target, now applied to a subset the block target was
not sized for.

**Status:** RESOLVED by D29.

---

## Q6 — A1.4's prompt does not name the unit of "fraction of panels confidently resolvable"

**RESOLVED 19 November 2026 by D26** (written by the agent under explicit authorisation): fraction of blocks with at least one assay confidently resolvable, reported per depth.

**Raised:** 19 November 2026, by the D23 pre-dispatch check on A1.4. A1.4 has **not** been run.
**Blocks:** A1.4's third deliverable, and through it the K1 judgement in D12.
**Why it is a decision:** it fixes the unit of analysis of a quantity that a kill criterion is
judged against.

**The defect.** A1.4 must report "the fraction of panels that would receive a confident
`resolvable` verdict under that interval", and implementation plan §1.4 attaches a 30%
threshold to it. The grid has no object called a panel: it has 20 blocks, 4 spans, and 80
(block, span) pairs, and resolvability is a property of the pair. The three available readings
differ by 25 percentage points at full depth, before any interval is applied:

| reading | fraction resolvable at full depth |
| --- | ---: |
| (block, span) pairs | 53 of 80 = **66.2%** |
| blocks resolvable at all four spans | 12 of 20 = **60.0%** |
| blocks resolvable at any span | 17 of 20 = **85.0%** |

A 30% threshold judged against a quantity with a 25-point definitional range is not a test.

**A second unnamed unit in the same clause.** The fraction also depends on the depth at which
the interval is evaluated, and the prompt does not say which. A1.3's bound is keyed on depth,
so the equivalent quantity here has a value per depth, not one value.

**Options.**

| | Reading |
| --- | --- |
| a | (block, span) pairs — matches the unit resolvability is defined on, and matches A1.3's rows |
| b | Blocks, requiring all spans — the conservative reading; a block counts only if every assay works |
| c | Blocks, requiring any span — matches the tool's actual question, which is whether *some* assay resolves the panel |

Option (c) is closest to what Regioneer does for a user, who wants one workable assay rather
than four. Saying that is not choosing it.

**Also to settle:** the depth at which the fraction is reported — one value per depth, or one
value at the D13 abstention depth of 12.4.

**Status:** RESOLVED by D30; A1.4 routes (c) and (b) both ran. Its first two deliverables, the coverage
distribution and the median interval width, are unaffected and could run now if you want them
separated from the third.

---

## Q7 — A1.4's model does not fit in either engine the prompt names

**RESOLVED 19 November 2026 by D30** (written by the agent under explicit authorisation): routes (c) and (b) ran; the model is not fittable and need not be, because the population is a mixture of degenerate and non-degenerate pairs.

**Raised:** 19 November 2026, on attempting A1.4's first two deliverables. **A1.4 was not run**
and produced no coverage figure, interval width, or model object.
**Blocks:** A1.4 entirely, and through it the K1 judgement in D12.
**Why it is a decision:** every route forward changes the model, the engine, or the stated
split count.

**Measured obstacles** (full detail and probe scripts in `results/a1_4_feasibility.md`):

1. **lme4 cannot express the model.** It carries one scalar residual SD and cannot give the
   residual variance a block-level random effect.
2. **brms fits it but does not converge and is too slow.** Largest R-hat 3.01 at 2 chains ×
   1,000 iterations, with low BFMI and low ESS. A refit with compilation reused takes 265.1 s,
   so the specified 1,000 splits costs about 74 hours before any increase in iterations.
3. **The failure is localised.** In glmmTMB, which fits in seconds, the model converges cleanly
   with a random intercept and a block-constant sigma, and fails with NaN standard errors
   whenever the residual variance is given a block-level random effect — with or without the
   response rescaled. The failing component is the one A1.4 exists to test.

**Options.**

| | Route | What it costs |
| --- | --- | --- |
| a | Keep the model, add weakly informative priors on the random-effect SD of log-sigma, run longer chains in brms | Needs a prior choice and a reduction in the split count, both decisions. At 265 s per refit even 50 splits is about 4 hours |
| b | Add span to the model. Each block currently pools four spans with different resolvability, which is a candidate source of the multimodality | Changes the model form. Untested; may or may not fix convergence |
| c | Drop the block-level random effect on the residual variance, keeping a random intercept and a depth-varying but block-constant sigma | Converges in 0.1 s and makes 1,000 splits trivial, but removes the component that distinguishes A1.4 from complete pooling, which is the thing being tested |
| d | Estimate per-block residual SD outside the joint model, then model those estimates against depth | A different estimator, with its own uncertainty propagation to specify |

Option (c) is what the forbidden clause anticipated and warned against. Option (b) is the only
one that might preserve the estimand without a cost decision, and it is untested.

**Cause found, 19 November 2026 (probe 4).** Nine of the twenty blocks have residual variance
of exactly zero at every depth — SD about 1e-16, largest absolute bias about 1e-15. All nine
have `ceiling_full` = 1.0 and `resolvable_full` = 1 everywhere. A block whose members share no
haplotype has a ceiling of 1.0, and subsampling only removes sequences and can never create a
collision, so its bias is identically zero by construction. The specified model asks a normal
random effect to cover log-sigma near −37 for those nine and near −4 for the other eleven. It
cannot, and that is why both engines fail. Among the eleven blocks that do have dispersion it
is real and large: between-block SD of the cell SDs is 129–153% of the mean cell SD against a
sampling-noise floor near 8%.

**This is a data property, not a tooling property.** No package in any language fits a normal
random effect to a distribution with a point mass at zero, so switching from R to Python does
not address it.

**Two further options this opens.**

| | Route | What it costs |
| --- | --- | --- |
| e | Fit the dispersion model only on blocks where dispersion exists, and treat zero-dispersion blocks as a separate, exactly-known case | Honest and simple, but the frame for the coverage claim becomes 11 blocks, not 20, and that is a frame decision under D19 |
| f | Model dispersion with a distribution that admits zero — a hurdle or mixture on the variance component | Keeps all 20 blocks and the estimand, but is a new model form and needs its own specification |

Route (e) has a consequence worth stating before it is chosen: a zero-dispersion block is one
where the ceiling estimate is exactly right at every depth, so excluding those blocks from the
model excludes the easiest cases and the coverage figure would then describe only the harder
eleven.

**Status:** RESOLVED by D30; A1.4 routes (c) and (b) both ran.

---

## Q8 — K1 names a coverage threshold but not the statistic it applies to

**RESOLVED 19 November 2026 by D27** (written by the agent under explicit authorisation): K1's 0.93 applies to the median, with the worst fold or split printed beside every coverage figure.

**Raised:** 19 November 2026, on completing A1.4 route (c). Flagged by the D23 check.
**Blocks:** the K1 judgement itself, for both A1.3 and A1.4.
**Why it is a decision:** on A1.4's result the choice of statistic decides whether K1 passes.

D12's K1 reads "a one-sided lower bound with out-of-sample coverage ≥ 0.93". It does not say
whether that is the median across folds, the mean, or a worst-case floor. A1.3's prompt asked
for the median; A1.4's did not say.

| result | median across folds | mean across folds | worst fold |
| --- | ---: | ---: | ---: |
| A1.3, depth-keyed one-sided bound, 1,000 splits | 0.9507 | 0.9311 | 0.6803 |
| A1.4 route (c), one-sided lower, 20 LOBO folds | 0.9975 | 0.9419 | 0.5725 |
| A1.4 route (c), two-sided 95%, 20 LOBO folds | 0.9975 | 0.9261 | 0.3750 |

Median and mean both clear 0.93 for the one-sided readings. A worst-case reading fails every
one of them. The gap is not noise: both distributions are strongly left-skewed, and in A1.4 the
high values come from blocks where the bias is identically zero so that any interval covers,
while the low values come from the non-resolvable blocks the tool exists to handle.

**Options.** (a) median across folds; (b) mean across folds; (c) a floor, for example no fold
below some value; (d) median plus a separate stated floor, so the headline and the worst case
are both on the record.

**Status:** RESOLVED by D27; K1 applied in D28.

---

## Q9 — The prevalence threshold defining habitat neighbour membership is undeclared, and no survey data is on disk

**Raised:** 23 November 2026, by the D23 pre-dispatch check on A4.
**Blocks:** A4 parts 1 and 2 — deriving candidate neighbour sets from public community
surveys, and recording per-habitat provenance. Through them it blocks **A1.5**, and through
A1.5 it blocks **K2**, which is the one kill criterion Stage 1 could not discharge.
**Why it is a decision:** A4's own forbidden clause says *"Do not choose the prevalence
threshold that defines neighbour membership — it is a DECISIONS.md entry."* No such entry
exists. `DECISIONS.md` mentions prevalence only inside D22, in an unrelated sense.

**Two separate obstacles.**

**(a) The threshold is undeclared.** A species belongs to a habitat's neighbour set when it
co-occurs with the target above some prevalence. That cut is a threshold and is not mine to
set. It also has a second undeclared parameter: prevalence *of what* — the fraction of samples
in which the species is detected at all, or at some minimum relative abundance. The two give
materially different neighbour sets, and the second needs its own cut.

**(b) No survey data exists locally.** Nothing habitat-related is on disk in either repository.
Deriving neighbour sets needs public community surveys — the implementation plan names infant
gut, adult gut, oral, skin, vaginal and soil or rhizosphere. Obtaining them is new data
collection of the same kind A1.7 required, and it needs its own activity and its own sources
named before it runs.

**What is not blocked, and has been built.** A4 parts 3, 4 and 5 are structural and do not
depend on the threshold: the `panels suggest` verb, the sensitivity output that names which
unlisted congeners would collide, and the open-panel rejection path. These are implemented
with the habitat data supplied as an input rather than assumed, so that declaring the
threshold is the only remaining step.

**Options for (a).**

| | Option | Consequence |
| --- | --- | --- |
| a | Detection prevalence ≥ some cut, for example 10% or 25% of samples | Simple and reproducible from most published survey tables. Sensitive to sequencing depth and to the detection floor of the original study |
| b | Prevalence at or above a minimum relative abundance, two cuts | Closer to what a practitioner means by "present in this habitat", but both cuts are thresholds and the second is rarely reported uniformly across surveys |
| c | Rank-based: the k most frequently co-occurring congeners | Avoids an abundance cut and gives a fixed panel size, which helps the design effect, but k is itself a threshold |
| d | Union of (a) across several surveys, with per-survey provenance recorded | Most defensible against a single survey's idiosyncrasies; widens the panel and so lowers resolvability, which is the conservative direction |

**For (b):** the survey sources must be named before collection, not chosen afterwards from
whatever produced a convenient panel.

**PARTLY RESOLVED 23 November 2026 by D34** (written by the agent at the project lead's
instruction): part (a) is settled — detection prevalence at 25%, union across declared
surveys, no same-genus restriction, with a 10% sensitivity analysis reported alongside. The
25% is recorded in D34 as a judgement rather than a derived figure.

**RESOLVED 23 November 2026 by D35 and D36.** Part (b) is settled: five declared habitats,
four from curatedMetagenomicData 3.20.0 and vaginal from Ravel 2011, with soil dropped from v1
because its best source measures dominance rather than detection prevalence. D36 adds two
consequences found by testing the resource: eukaryotes are excluded, and the prevalence
definition names its pipeline.

**Q9 is closed.** A4 parts 1 and 2 are unblocked.

**One threshold remains open and is not part of Q9:** whether to cap panel size. A 25% cut
selects 42 species on the skin study.

---

## Q10 — Ravel 2011 does not report prevalence in the form D34 requires, and the vaginal habitat may not be one habitat

**Raised:** 23 November 2026, while running A4 parts 1 and 2 under D35.
**Blocks:** the vaginal habitat panel only. The other four are built.
**Why it is a decision:** D35 names Ravel 2011 as the vaginal source. Changing a declared
source is a decision, so the departure is logged rather than made.

### (a) The declared source is not in the required form

D34 needs overall detection prevalence across the habitat. Ravel et al. 2011 (*PNAS* 108
Suppl 1:4680–4687) reports prevalence **stratified by community state type**, in supplementary
Table S6, which could not be retrieved. The figures available in the retrievable text are
nearly all per-CST rather than overall:

| figure | basis |
| --- | --- |
| *L. crispatus* 99.1% | of group I communities |
| *L. iners* 97.8% | of group III communities |
| *L. iners* 78.7%, *L. crispatus* 51.9% | of group IV communities |
| *Prevotella* sp. 68.5% | **of all samples** — the only overall figure found |

282 taxa were observed in total.

### (b) The deeper problem: the vaginal habitat is five habitats

The reason Ravel reports per-CST is that the vaginal microbiome is structured into five
community state types, four dominated by different *Lactobacillus* species and one diverse and
anaerobic. These are not noise around a central tendency; they are distinct community
configurations, and a woman's neighbour set depends on which she has.

**A single vaginal neighbour panel therefore averages across communities that genuinely
differ.** D34's union rule makes this worse rather than better: the union over all CSTs
produces a panel no individual woman's community resembles. This is the circularity the
implementation plan's Stage 4 names — the neighbour set is habitat-determined — appearing in
a sharper form than anticipated, because the habitat subdivides.

Whether other habitats subdivide similarly has not been checked. Gut enterotypes are a
comparable claim in the literature.

### What was built in the meantime

`habitat_panels/vaginal_PROVISIONAL.tsv`, from the 96 curatedMetagenomicData vaginal samples,
**clearly marked provisional and departing from D35**. At the 25% cut it yields 6 species:
*L. crispatus* 0.500, *L. jensenii* 0.458, *L. iners* 0.448, *Ureaplasma parvum* 0.312,
*Gardnerella vaginalis* 0.281, *L. gasseri* 0.260. Biologically sensible, but on 96 samples
and from a source D35 did not name for this habitat.

### Options

| | Option |
| --- | --- |
| a | Retrieve Ravel's Table S6 and compute an overall prevalence from it, keeping D35 as written |
| b | Amend D35 to name curatedMetagenomicData for vaginal, accepting 96 samples, and record the thinness |
| c | Treat the five community state types as five declared habitats rather than one, which follows the biology but multiplies the Stage 6 curation target |
| d | Drop vaginal from v1 as soil was dropped, leaving four habitats, still within the plan's four-to-six range |

Option (c) is the one that takes the finding seriously; it is also the most expensive and it
changes the habitat count the rest of Stage 4 and Stage 6 are sized against.

**RESOLVED 24 November 2026 by D40.** Vaginal is retained. The agent's recommendation to drop it was wrong: vaginal has the best reference coverage of all five habitats at 100% of species at depth 12, and 96 samples gives a prevalence interval of about ±0.10, which is adequate. The community-state-type finding stands as a finding.

**Status:** RESOLVED by D40.

---

## Q11 — D34's no-same-genus rule makes every panel in a habitat identical

**Raised:** 24 November 2026, by the panel-level analysis in A1.5.
**Blocks:** nothing immediately. It affects what `panels suggest` returns and what Stage 6
curates.
**Why it is a decision:** D34 settled this clause explicitly, and changing it is a decision.

**The finding.** D34 records "No same-genus restriction", reasoning that including a
non-congener that does not collide costs nothing while excluding one that does invalidates
the answer. That reasoning is sound about *not excluding*. Taken as the construction rule it
has a consequence that was not anticipated: a target's neighbours become the most prevalent
other species in the habitat, which is **the same set for every target in that habitat**.

Two consequences follow:

1. **Panels stop distinguishing targets.** Every adult-gut query returns the same 112
   neighbours. The panel carries no information about the target.
2. **Coverage becomes a cliff.** All panels share a thinnest member, so they all pass or all
   fail together. Adult gut on the deposit tier reads 51.3% of panels at depth 12 with a cap
   of 4 neighbours and 0.0% with a cap of 8, because the eighth most prevalent species falls
   below threshold and takes every panel with it.

Restricting to congeners gives panels that differ by target, a median of 2 to 6 neighbours,
and no cliff. Those are the figures in `results/coverage_by_frame.md` section 5b.

**Options.**

| | Option |
| --- | --- |
| a | Keep D34 as written and accept identical panels per habitat |
| b | Amend D34: neighbours are congeners present in the habitat above the cut |
| c | Two-part rule: congeners above the cut, plus any non-congener in the habitat shown to share a haplotype with the target at the evaluated assay — which is what `panel_sensitivity()` already computes |
| d | Keep D34 for the suggested panel and report the congener subset separately |

Option (c) is the one that honours D34's stated reasoning — it excludes no colliding species —
while producing panels that differ by target. It also makes panel membership assay-dependent,
which is consistent with D2 having already made eligibility assay-dependent.

**RESOLVED 24 November 2026 by D38**, and not by the option the agent pointed to. Panels are congeners above the prevalence cut plus non-congeners within a declared taxonomic distance, using taxonomy and prevalence only. The agent's suggested addition of collision-shown species was rejected as circular: it uses the collision calculation to build the panel that calculation is evaluated on, and no user could apply it prospectively.

**Status:** RESOLVED by D38.

---

## Q12 — K2 does not name the unit its 30% applies to, and the choice decides whether it fires

**Raised:** 24 November 2026, after A1.5 produced the first unselected-frame coverage figures.
**Blocks:** the K2 judgement.
**Why it is a decision:** it fixes a unit of analysis, which `CLAUDE.md` places on the
never-decide list. It is also the precise situation D13's own basis warns about — a threshold
reading chosen after seeing what each reading gives.

D12's K2 reads "if panel-level coverage at the D13 tolerance is below 30% **on an unselected
frame**", singular. There are four frames, and coverage differs sharply across them.

| habitat | panels | coverage at depth 12 |
| --- | ---: | ---: |
| oral | 137 | 6.6% |
| adult gut | 74 | 27.0% |
| skin | 28 | 57.1% |
| infant gut | 17 | 76.5% |

| reading | value | K2 |
| --- | ---: | --- |
| 1. pooled over all 256 panels | 22.7% | **fires** |
| 2. per habitat | — | **fires in 2 of 4** |
| 3. worst habitat | 6.6% | **fires** |
| 4. mean across habitats | 41.8% | does not fire |
| 5. median across habitats | 42.1% | does not fire |

**Two readings fire, two do not, one is mixed. The reading is the decision.**

**A note on the agent's own conduct here, recorded because it is the failure mode this project
guards against.** The agent recommended reading 2 to the project lead before computing the
others, and reading 2 is among the more favourable. The recommendation was made on a
principled argument — that the project's thesis is habitat-dependence, so a single pooled
number contradicts it — but it was offered without stating that the alternatives give a
harsher answer. That is a threshold reading advanced without its alternatives on the table.
The agent corrected this unprompted on the next turn; it is logged so the sequence is on the
record rather than only the conclusion.

**The substantive argument for each, stated without preference.**

*For pooling (reading 1):* every panel is one case a user might bring, and they should count
equally. 22.7%.

*Against pooling:* the pooled denominator is 53.5% oral, because the mouth happens to contain
many congeners and therefore generates many panels. The pooled figure is largely an oral
figure, weighted by a property of oral biology rather than by anything about coverage.

*For per-habitat (reading 2):* coverage is demonstrably habitat-dependent, which is the
project's own central claim, and a single number asserts the opposite.

*Against per-habitat:* it converts a single pass-or-fail criterion into four, which is a
change to the criterion's structure and not only to its unit.

*For worst-habitat (reading 3):* it matches the logic of `min_depth` already adopted in D29 —
a panel is as reliable as its worst member, so a tool is as reliable as its worst habitat.
This is the reading most consistent with decisions already taken.

**RESOLVED 24 November 2026 by D39**, and by none of the five readings tabulated above. K2 is evaluated per habitat. The single-number readings each fail on their own terms, and the reversal test confirms the rule does not bend to the result. **The tabulated figures are themselves superseded by D37**: they were computed on uncapped panels and measure panel construction rather than reference coverage.

**Status:** RESOLVED by D39.

---

## Q13 — D38 names no taxonomy version, and genus assignments have materially changed

**Raised:** 24 November 2026, by the oral rebuild.
**Blocks:** nothing immediately. It affects every habitat's panel construction.
**Why it is a decision:** fixing a taxonomy version is a method choice, and D38 is silent on it.

**The finding.** D38 builds panels from congeners, which means panel membership depends on
genus assignment. **16 of 158 oral species carry a different genus in eHOMD v4.2 than in the
MetaPhlAn naming the habitat lists use.** The revisions are substantial, not cosmetic:
*Prevotella* split into *Segatella* and *Hoylesella*; *Leptotrichia* into *Pseudoleptotrichia*;
*Actinomyces* into *Schaalia*; *Eubacterium* into *Anaerovoracaceae* groups, *Peptoanaerobacter*
and *Hornefia*.

**It changes a number.** Oral's complete-genome coverage reads 5.8% under MetaPhlAn genera and
8.0% under eHOMD genera, on identical reference counts. Only the panel membership differs.

**Scope.** The oral rebuild measured this for oral alone. The other four habitats use MetaPhlAn
genera and have not been checked against a current taxonomy. The gut and skin lists contain
genera subject to the same kind of revision — *Lactobacillus* has been split into more than
twenty genera, which bears directly on the vaginal panels.

**Options.** (a) Declare MetaPhlAn's taxonomy as the panel taxonomy, since the habitat
prevalences are computed in it and mixing is worse than being dated. (b) Declare a current
reference taxonomy, for example GTDB at a named release, and re-map every habitat list to it.
(c) Habitat-specific: eHOMD for oral, a general source elsewhere — which mixes taxonomies
across habitats and makes cross-habitat comparison unsafe.

Option (a) has an argument beyond convenience: the habitat lists and the prevalences attached
to them are MetaPhlAn output, so adopting a different taxonomy for panel construction alone
would pair prevalences computed under one naming with panels built under another.

**RESOLVED 24 November 2026 by D44**, with three further entries the question turned out to require: D45 (lumped analysis unit where the prevalence source cannot resolve a species), D46 (congener membership as the union over taxonomy versions), D47 (a fourth standing check on version, amending D11) and D48 (decomposition of taxonomy-driven coverage changes). The scoping was widened on execution: the question named one taxonomy version, but the pipeline has two sources with independent versions, so a declaration binding one would not have bound.

**Status:** RESOLVED by D44–D48.

---

## Q14 — The oral verdict is entirely conditional on the keying statistic, which D29 records as provisional

**Raised:** 24 November 2026, by a direct test of the exposure.
**Blocks:** nothing operationally. It qualifies the project's headline claim.
**Status of A1.2:** **re-run, 19 November**, under D22. `results/ragged_depth_k.csv` (80,800
rows) and `results/ragged_depth_k_models.md`. This entry is not about whether it ran.

### What A1.2 found

| criterion | favours | margin |
| --- | --- | --- |
| in-sample AIC, 28,600 rows | `mean_depth` | 768.6 units |
| held-out panels, log-loss | `min_depth` | 0.4883 against 0.6123 |
| held-out panels, AUC | `min_depth` | 0.7735 against 0.6178 |

D29 selected `min_depth` on the held-out criterion, because the rule is applied to panels the
tool has never seen. **That is a substantial margin and the right criterion.** The weakness is
the base: the modelling set held **8 panels**, with per-panel wrong-call rates from 0.0018 to
0.5704. D29 records the selection as provisional and defers the freeze to Stage 6's exit.

### The exposure, measured

Deposit tier, k = 7, bar 13, K2 at 30%:

| habitat | `min_depth` | K2 | `mean_depth` | K2 | flips |
| --- | ---: | --- | ---: | --- | --- |
| vaginal | 100.0% | service | 100.0% | service | no |
| infant gut | 76.5% | service | 100.0% | service | no |
| skin | 57.1% | service | 100.0% | service | no |
| adult gut | 40.5% | service | 54.1% | service | no |
| **oral** | **14.5%** | **FIRES** | **77.5%** | **service** | **YES** |

**Oral is the only habitat that flips, and it flips across almost the whole range.**

The mechanism is visible in oral's own numbers: **median `min_depth` 2 against median
`mean_depth` 28**. Oral panels contain a few very thin members among otherwise well-sequenced
ones, so the two statistics diverge further there than anywhere else. **87 of 138 oral panels
(63.0%) sit in the flip zone** — mean at or above 13 while the minimum is below.

### Why this matters beyond the number

The project's strongest finding is that the clinically most-used habitat cannot be served.
**That claim rests entirely on a parameter D29 marks as provisional and bases on 8 panels.**
No other verdict in the project has this property; the other four habitats are service under
either statistic.

The tolerance compounds it. D13's 10% was calibrated on uniform-depth subsampling, where the
minimum and the mean coincide by construction. The claim that panels passing the gate have a
wrong-resolvable rate at or below 10% therefore requires the minimum to be the statistic the
error actually tracks — which is what A1.2 tested on 8 panels and what Stage 6 is meant to
settle on more.

### Options

| | Option |
| --- | --- |
| a | Report the oral verdict as conditional on `min_depth`, with the `mean_depth` figure stated beside it, exactly as D27 requires a worst-case beside every coverage median |
| b | Hold the oral claim until Stage 6 curation re-settles the keying statistic on more panels |
| c | Report both statistics for every habitat as a standing sensitivity, which makes the dependence visible everywhere rather than only where it bites |

Option (a) follows a pattern the project has already adopted twice. Option (c) is its
generalisation and costs nothing, since both numbers are computed.

**Status:** **RESOLVED by the project lead, 25 November 2026 — option (c), both statistics for every habitat as a standing sensitivity.**

Written as **D62**. It costs nothing, since both numbers are already computed, and oral is the
headline habitat resting entirely on a statistic D29 marks provisional and does not freeze
until Stage 6 exits.

---

## Q15 — D13 declares a tolerance for one verdict branch and is silent on the other

**Raised:** 24 November 2026, after the calibration work in
`results/unseen_mass_calibrated.md` and the confusion tables in
`results/confusion_brucella_rhizobium.md`. **Reframed the same day** at the project lead's
direction: the question is not which bound form to adopt. It is that no criterion exists by
which to choose, because the second tolerance has never been declared.
**Blocks:** A2.9 (`abstain()`), and with it every verdict the package can assign.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Choosing or changing a threshold,
tolerance, cutoff, or sample size" is on the never-decide list, and so is "Adding, removing, or
substituting a method, model, baseline, or dependency". This entry asks for the first; the
second then follows from it.

### The gap

D13 declares a maximum rate of wrong **resolvable** verdicts of 10%. It says nothing about
wrong **not resolvable** verdicts. That silence was deliberate and the asymmetry is real: a
wrong "resolvable" verdict propagates into published identifications, while a wrong "not
resolvable" verdict costs the user an assay they could have run. It is why D13 is one-sided and
why A1.3 built a one-sided bound.

But not governed is not the same as does not matter. A tool that over-refuses stops being used,
and the measured over-refusal is large: at depths below 13 on brucella, the fixed rule refuses
99.0% of cases it could have served correctly.

### Why this must be settled before a form is chosen

Forms A and A2 are **identical on the resolvable branch, by construction**. In
`results/unseen_mass_calibrated.py` the upper margin is assigned
`up["A"][m] = up["A2"][m] = qH_hi[d]`, and the resolvable branch is `(dobs + up[k]) < TOL`,
which reads only `up`. The two therefore return the same "resolvable" verdict on every one of
the 240,400 draws; the measured 3.85% each is a consequence of that identity, not evidence for
it. A2's lower margin `lo["A2"][m] = qH_lo[d]` touches only the second branch.

So the entire difference between A and A2 lies in a branch D13 does not govern:

| | form A | form A2 |
| --- | --- | --- |
| error on "resolvable" | 3.85% | 3.85% (same rule) |
| error on "not resolvable" | 4.34% | 3.67% |
| draws answered | 50.0% | 49.2% |

A2 buys 0.67 points of error on the second branch with 0.8 points of coverage, also on the
second branch. With no declared tolerance for that branch, there is nothing to weigh either
figure against, and the choice would come down to taste.

### The proposal on the table

Declare a second tolerance, explicitly subordinate to D13:

- a maximum rate of wrong "not resolvable" verdicts, set **looser** than D13's 10% — the
  project lead's stated figure is **25%**, described as defensible;
- **reported rather than guaranteed**, unlike D13;
- with the reason for the asymmetry stated in the decision itself, so the looser figure is not
  read as a weaker standard applied carelessly.

Every form in the table already sits inside 25% on the second branch, so declaring it does not
by itself select a form. What it does is make the question answerable.

### What then remains, and the answer to it

Once the second tolerance exists, the project lead's criterion is: if A2 improves the secondary
branch at genuinely no cost on the primary, take it, because a free gain needs no
justification; prefer A only if A2 buys that gain with extra parameters or harder verification,
which matters for a rule intended to be frozen. Measured against that criterion:

- **Cost on the primary branch: none, and not merely none in measurement.** The two forms are
  the same rule there, as shown above.
- **Extra parameters: one more fitted curve, 20 numbers.** A fits a 90th-percentile margin at
  each of the 20 depths from 2 to 125. A2 fits a 10th-percentile margin at the same 20 depths
  by the same leave-one-block-out procedure. 20 fitted values become 40. No new functional
  form, no new input, no new estimator — the same quantile machinery pointed at the other tail.
- **Extra verification: one more out-of-sample coverage check.** A1.3 validated the upper curve
  at 0.9507 against a nominal 0.95. The lower curve needs the same check against a nominal
  0.10. That is one additional run of a procedure already written, not new validation work.
- **Cost on the secondary branch: 0.8 points of coverage**, which is the thing the new
  tolerance would govern.

The one caveat that applies to both forms equally: the margin's own sampling error is
uncorrected, and it binds hardest where it matters. At depth 125 only 28 cells remain to fit
the margin, against 133 at depth 2. At depths 12 to 15 the per-fold spread of the upper margin
straddles 0.01, with four blocks (veillonella, francisella, acetobacteraceae, streptomyces)
carrying the tail. A2's lower curve is fitted on the same cells and inherits the same exposure.
This is work, not a decision, and it is not a reason to prefer one form over the other.

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | Declare the second tolerance at 25%, reported not guaranteed, then adopt A2 | Answers the question against a criterion. A2's gain is free on the primary branch and costs 20 fitted numbers and one validation run |
| b | Declare the second tolerance at 25%, then adopt A | Keeps the rule to one fitted curve. Leaves the second branch at 4.34%, well inside 25%, so the looser tolerance makes A defensible too |
| c | Declare the second tolerance at a different figure | The figure changes which forms clear it; all five currently do |
| d | Decline to declare a second tolerance | Leaves the choice between A and A2 with no criterion, and leaves over-refusal unmeasured against anything |

### Supporting evidence

140 cells, 20 blocks x 7 spans, target-only subsampling at 20 depths from 2 to 125, 100
replicates, 240,400 draws. Margins fitted leave-one-block-out, so every figure is out of
sample. Unit of analysis: the (block, span, depth, replicate) draw. Source:
`results/unseen_mass_calibrated.py`.

| rule | answers | error | error on "resolvable" | error on "not resolvable" |
| --- | ---: | ---: | ---: | ---: |
| naive | 100.0% | 8.91% | 10.36% | 4.34% |
| fixed T=13 | 47.6% | 5.72% | 5.50% | 6.29% |
| form 0 (Good-Turing point) | 46.4% | 5.21% | 6.16% | 4.34% |
| form A (pooled q90) | 50.0% | 4.08% | 3.85% | 4.34% |
| form B (conformal residual) | 49.8% | 4.97% | 5.55% | 4.34% |
| form A2 (q90 both sides) | 49.2% | 3.77% | 3.85% | 3.67% |
| form B2 | 45.7% | 5.32% | 5.55% | 5.01% |

The two blocks where a fixed threshold fails in opposite directions
(`results/confusion_brucella_rhizobium.md`):

| | fixed T=13 | form A |
| --- | --- | --- |
| brucella, depths 2-12, 7 hard cells | serves 0.0%, refuses unnecessarily 99.0% | serves correctly 99.0%, wrong 0.0% |
| rhizobium, depths 13-125, hard cells | serves correctly 40.3%, **wrongly 59.7%** | serves correctly 40.3%, wrongly 7.9%, refuses correctly 51.8%, loses 0.0% coverage |

Two further facts about the second branch, which is what the new tolerance would govern:

1. **It is unguarded in forms 0, A and B.** 8.69% of draws have a hidden deficit below zero,
   reaching 17.2% at depth 50, concentrated in sphingomonas and stenotrophomonas. The logged
   8,000-row grid corroborates it: 31.5% of its rows have negative bias and its mean bias is
   about zero. A1.3's prose explanation — that the bound is optimistic because unobserved
   haplotypes cannot be seen to collide — is true of a haplotype's presence and false of its
   weight.
2. **No panel-blind form can speak below depth 20.** Pooled q90 of the hidden deficit first
   falls below 0.01 at depth 20; beneath that the margin exceeds the whole tolerance, so
   `observed + margin < 0.01` is unsatisfiable for every panel. Median Good-Turing point
   estimate is 0.2500 at depth 2, 0.0269 at depth 13 and 0.0183 at depth 20 — 25.0x, 2.7x and
   1.8x the entire tolerance. Only a panel-specific term can speak there.

**Status:** **RESOLVED by the project lead, 25 November 2026 — declare the secondary tolerance at 25%, measured **per depth** as in D59, reported rather than guaranteed.**

Written as **D60**. The quantity is **error among refusals** — wrong "not resolvable" verdicts
over all depth-based "not resolvable" verdicts. Every depth stratum clears 25%: worst stratum
**17.17% at depth 50** (n = 2,819 calls), margin 7.8 points; pooled 6.29% (n = 31,293) reported
descriptively.

Two refinements the project lead added on approval. **Taxonomic refusals are excluded from the
denominator**, not merely counted separately: given the declared reference source genuinely holds
one taxon, `not_resolvable` is correct at that resolution, such a refusal cannot be wrong, and
leaving it in would dilute the rate with cases incapable of error (D65). **Over-refusal remains
ungoverned, deliberately, and reported** — it is a coverage cost rather than a correctness
failure, and a tolerance on it would licence trading primary error for coverage, the trade D13
exists to forbid. Brucella's 99.0% refused-unnecessarily figure is reported wherever the rule's
coverage is.

The bound-form question this entry was reframed around **dissolved rather than being answered**:
forms A and A2 are margins on the unseen-mass estimator, which descends to Tier 2 under D57, so
neither is adopted and neither needs to be.

---

## Q16 — Both tiers of the refusal rule carry a single fixed depth where the structure has two fields

**Raised:** 24 November 2026, while building `regioneer/inst/extdata/refusal_rule.tsv`.
**Revised the same day** at the project lead's direction: the genome tier's 7 is the same
defect as the deposit tier's 13 and gets the same treatment, rather than being singled out.
**Blocks:** nothing by itself. It is subsumed by Q15, since an adopted bound form would replace
both fields.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Choosing or changing a threshold,
tolerance, cutoff, or sample size" is on the never-decide list.

**Evidence.** D49 gave the refusal rule two depth fields and set both at 13 for the deposit
tier, recording verbatim that the data does not say 13 is wrong and 72 right, but that both
fixed values are the wrong form. The complete-genome tier's value of 7 appears in D33 and D41
and is used throughout the Stage 1 coverage work, including D43's habitat verdicts and the
L. jensenii depth check in D45. It is consistent, and no other value is in use anywhere in the
project.

The defect is identical across the two tiers: a single value standing in a structure that now
has two fields, citing decisions that predate that structure. Inventing a different value for
the genome tier would not fix it and nothing in the data supports one. All ten rows are
therefore marked `status=provisional` and cite D49, and all ten carry the same caveat — the
data does not authorise a different fixed value, it says fixed values are the wrong form. The
genome rows additionally record in their `note` that the 7 is D41's tier value rather than a
figure D49 states.

The live exposure is small. R06 and R08 carry `applicable=no` under D43, because copy-aware
analysis is unavailable for adult gut and oral, so only three genome-tier rows carry a value
that anything would read: R07 infant gut, R09 skin, R10 vaginal.

**Options.**

| | Option |
| --- | --- |
| a | Leave all ten rows provisional and let Q15 replace the fields, since an adopted bound form makes both fixed values obsolete |
| b | Confirm 13 and 7 as the fixed values by writing them into a numbered decision, making the transcription authorised rather than carried over |
| c | Set different values for the two fields within a tier, as D49 considered and declined for deposits |

**Status:** **RESOLVED by the project lead, 25 November 2026 — option (b), confirm 13 and 7 in a numbered decision with D49's wrong-form caveat retained.**

Written as **D61**. Under D59's per-depth reading this is a confirmation rather than a
transcription: 13 is the depth at which measured per-depth error, 9.80%, sits at D13's declared
10%, which is what D13 derived 12.4 to be.

At the project lead's direction **7's derivation is written out in full in the decision**, with
each step's unit, so a reader need not open three other entries: D13's 10% → depth **12.4**
(independent organisms per species, `gLM-screened`, one 16S sequence per organism; five-depth
curve, R² = 0.98) → ÷ **2.00×** (effective independent organisms per organism contributing its
full copy set, relative to one contributing one sequence; A1.7, D33) → **6.2** → ceiling under
D41 → **7**. Two qualifications travel with it: the multiplier is an information-equivalence
measurement rather than a direct error refit, and 2.00× rather than 5–7× because a genome's
median 3.95 copies carry only 1.42 distinct sequences.

---

## Q17 — The freeze digest is md5, because sha256 would add a dependency

**Raised:** 24 November 2026, building the checksum interface for the rule table.
**Blocks:** nothing now. It binds when the rule is frozen at Stage 6 exit (D29).
**Why it is a decision, not implementation:** `CLAUDE.md` — "New dependencies require an
`OPEN_QUESTIONS.md` entry first."

**Evidence.** The implementation plan fixes the package's imports at Biostrings, data.table,
jsonlite, cli and yaml. R 4.6.0 ships no sha256 in base or in `tools`; `tools::md5sum()` is the
only digest available without a new import. `openssl` and `digest` are both installed on the
development machine, so either would work, but adding one is an import change.

**Why md5 is the right choice here, stated so the objection has its answer in place.** The
threat this digest addresses is accidental drift in a file under version control, not
adversarial tampering. Nobody is constructing an md5 collision against a thirteen-column
refusal-rule table; there is no attacker and no incentive. Adding `digest` or `openssl` to a
package deliberately kept dependency-light is a real and permanent cost — every installation,
every environment, every reviewer's build — paid for a property the use case does not need.
Git's own content addressing sits underneath the file already, so the recorded digest is a
second independent layer rather than the only thing standing between the table and an
undetected edit.

**Correction, 27 November 2026 (the project lead's own words): the sentence above is false as
written, and should be amended.** This project had no git repository at all until 27 November
2026 — confirmed directly, not assumed, when the agent ran `git status` and got "fatal: not a
git repository" the same day. At the time this rationale was written (24-25 November), the md5
digest was **the only layer**, not a second independent one; there was no git history
underneath it for anything to sit on top of. **The decision itself still stands** — md5
remains adequate for its actual purpose, detecting accidental drift rather than defeating an
adversary, and that argument does not depend on git existing. Only the stated justification was
wrong. The claim is now true going forward, since this project is a git repository as of 27
November 2026 (initial commit `6edf2d6`), which is one more reason the repository needed to
exist regardless of this one sentence. This is recorded as a correction rather than a silent
edit, per this project's own rule against superseding a prior record without saying so.

The naming risk is handled separately and in code. The metadata records `digest_algorithm`
beside `digest`, and `refusal_rule_frozen()` refuses to compare two digests taken under
different algorithms, reporting the mismatch as a reason the rule is not frozen. So the label
can never drift from the computation, and a reader who expects sha256 is told what was actually
used rather than left to assume.

If a reviewer insists on sha256 regardless, it is a one-line change: add the import, swap
`tools::md5sum()` for the library call, and update `refusal_rule_algorithm()`. The algorithm
check then catches every previously recorded digest as incomparable, which is the correct
behaviour.

**Options.**

| | Option |
| --- | --- |
| a | Keep md5, with the rationale above recorded against the eventual objection |
| b | Add `digest` to Imports and freeze on sha256 |
| c | Add `openssl` to Imports and freeze on sha256 |

**Status:** **RESOLVED by the project lead, 25 November 2026 — option (a), keep md5, with the rationale recorded.**

Written as **D67**. The threat is accidental drift in a version-controlled file rather than
tampering; no adversary exists in this project's threat model; `tools::md5sum` is in base R while
sha256 needs an import against a deliberately fixed dependency list. It binds at the Stage 6
freeze under D29, so nothing is recorded yet.

**Two corrections, 27 November 2026.** First, "a version-controlled file" was also not yet true
when this was written — the project had no git repository until 27 November; it is one now
(initial commit `6edf2d6`, confirmed, not assumed). Second, "Written as D67" describes an
intention that was never actually carried out: `DECISIONS.md` has no D67 entry, checked
directly (`grep -n "D67" DECISIONS.md` returns nothing). This resolution's rationale lives only
here, in Q17. Whether to add it to `DECISIONS.md` as an actual D67 is the project lead's call,
not recorded as done until it is.

---

## Q18 — D46's wording and D46's measured table are two different operations

**Raised:** 24 November 2026, A3.2.
**Evidence:** `results/a3_2_taxonomy_crosswalk.md` §4, `results/taxonomy_crosswalk.tsv`,
`results/a3_2/crosswalk_summary.json`.
**Blocks:** applying D46's union rule to build habitat panels. Does not block A3.1 extraction,
which keys on taxid rather than on genus.

**D46's table reproduces exactly.** At the 0.25 prevalence cut, on the 488-label frame, with
`results/a1_5/panel_level2.py`'s construction, panel counts per habitat:

| habitat | species at cut | current naming | D46's union | reconstruction |
| --- | ---: | ---: | ---: | ---: |
| adult_gut | 113 | 74 | 76 | **76** |
| infant_gut | 35 | 17 | unchanged | **17** |
| oral | 158 | 137 | 138 | **138** |
| skin | 37 | 28 | unchanged | **28** |
| vaginal (provisional) | 6 | 4 | unchanged | **4** |

The scope that reproduces all five is: MetaPhlAn label genus, union NCBI current genus, union
the two split pairs *Bacteroides*/*Phocaeicola* and *Actinomyces*/*Schaalia* named by hand in
`results/taxonomy_version_checks.md` §4. Both halves are load-bearing. The two pairs alone give
adult gut 74 → 74; the NCBI current genus alone gives oral 137 → 137.

**D46's wording gives different numbers.** "An organism is a congener of the target if it is one
under either the current or the prior circumscription", applied to every prior genus NCBI records
in `<Synonym>` and `<EquivalentName>`:

| habitat | current naming | D46 as measured | D46's wording applied systematically |
| --- | ---: | ---: | ---: |
| adult_gut | 74 | 76 | **87** |
| infant_gut | 17 | 17 | **30** |
| oral | 137 | 138 | **146** |
| skin | 28 | 28 | **31** |
| vaginal (provisional) | 4 | 4 | **4** |

Both are reported; neither supersedes the other. The computations differ in one respect: D46 was
measured on two prior circumscriptions chosen by hand, and its wording admits every prior
circumscription NCBI records.

**Where the extra panels come from.** NCBI synonym lists reach back to nineteenth-century
wastebasket genera. *Bacteroides* is claimed as a prior genus by 37 of the 488 panel species,
*Eubacterium* by 20, *Clostridium* by 17, *Prevotella* by 16, *Bacillus* by 12, *Bacterium* by 9,
*Micrococcus* by 9. 60 of the 91 distinct prior genera are claimed by exactly one species and can
change nothing. Concretely: *Escherichia coli* carries prior genera *Bacterium* and *Bacillus*,
making it a congener of *Klebsiella pneumoniae*, *Faecalibacterium prausnitzii*,
*Flavonifractor plautii* and *Cutibacterium acnes*; *Veillonella parvula* carries *Micrococcus*
from *Micrococcus parvulus* (1898), joining *Staphylococcus epidermidis* in skin.

D46's justification — the union "can only add confusers, never remove them, so it cannot inflate
coverage" — holds in direction under either reading. Direction is not what differs. Magnitude is:
the systematic reading adds 13 panels to adult gut and 13 to infant gut, a habitat D46 records as
unchanged.

**Options.**

| | Option | adult_gut | infant_gut | oral | skin |
| --- | --- | ---: | ---: | ---: | ---: |
| a | D46's scope as measured: both versions' current genera plus the two named pairs. Amend D46's wording to say so. | 76 | 17 | 138 | 28 |
| b | D46's wording as written: every prior genus in `<Synonym>`/`<EquivalentName>`. Supersede the measured table. | 87 | 30 | 146 | 31 |
| c | A bounded reading — prior genera restricted by some stated rule, for example only prior genera that are themselves current genera of a panel member, or only reclassifications after a declared date. Needs the rule declared before it can be measured. | not measured | | | |

Option (c) is listed because it is the reading that matches D46's stated intent — restoring
*Phocaeicola* to *Bacteroides* panels — without the 1898 names. It is not measured here because
the bound is the decision.

**What the agent may not do:** fixing this scope is choosing which frame a result is computed on,
and D46 is frozen. No downstream number has been recomputed under any scope.

**Status:** **RESOLVED by the project lead, 24 November 2026 — option (c), with the bound
stated: a prior genus counts only when the prior and the current genus sit in the same family
under the declared taxonomy.**

The project lead's reasoning, recorded as given: the wastebasket reading is a defect in D46's
wording, not in the reading of it. "Union over declared versions" was written with *Phocaeicola*
in mind and was never bounded, so *E. coli* as a congener of *Cutibacterium acnes* via
*Bacterium* is a legitimate reading of what D46 says. The bound had to be derivable rather than
hand-listed, because the measured table depended on two pairs named by hand, which neither scales
nor reproduces. The principle: a genus split within a family is a phylogenetic refinement among
organisms that remain close relatives, which is exactly the case where removing the organism from
the panel loses a true confuser; a reassignment that crosses families corrects a historical error
and the two organisms were never close.

**Verified against the data, not taken on instruction** (`results/a3_2/resolve_genus_families.py`,
272 genus names, NCBI taxonomy retrieved 24 Nov 2026 — D44's declared reference version;
per-genus records in `results/a3_2/genus_cache/`). All six pairs the project lead named fall the
predicted way:

| prior genus | family | current genus | family | same family |
| --- | --- | --- | --- | --- |
| *Bacteroides* | Bacteroidaceae | *Phocaeicola* | Bacteroidaceae | yes |
| *Prevotella* | Prevotellaceae | *Segatella* | Prevotellaceae | yes |
| *Actinomyces* | Actinomycetaceae | *Schaalia* | Actinomycetaceae | yes |
| *Micrococcus* | Micrococcaceae | *Veillonella* | Veillonellaceae | no |
| *Bacillus* | Bacillaceae | *Escherichia* | Enterobacteriaceae | no |
| *Bacterium* | none (taxid 1869227 is a species, not a genus) | *Cutibacterium* | Propionibacteriaceae | no |

**The bound derives the hand-named table and finds one pair it missed.** Panel counts, cut 0.25,
Q20 rows excluded, unit = target species with ≥1 congener in its habitat
(`results/a3_2/family_bound_summary.json`):

| scope | adult_gut | infant_gut | oral | skin | vaginal |
| --- | ---: | ---: | ---: | ---: | ---: |
| current naming only | 74 | 17 | 137 | 28 | 4 |
| D46 as measured (two hand-named pairs) | 76 | 17 | 138 | 28 | 4 |
| **family bound** | **76** | **17** | **140** | **28** | **4** |
| 1980 Approved Lists instead of the family bound | 84 | 26 | 145 | 28 | 4 |
| unbounded synonym union | 87 | 30 | 146 | 31 | 4 |
| species at the cut | 113 | 35 | 157 | 37 | 6 |

Membership is **identical** to D46 as measured in four of five habitats, with no losses anywhere.
Oral gains two: *Arachnia propionica* (prevalence 0.438) and *Cutibacterium acnes* (0.289), both
formerly *Propionibacterium*, both Propionibacteriaceae, and each other's only congener in oral.
Under the hand-named list neither had a panel. *C. acnes* also carries prior genera *Bacillus*
and *Corynebacterium*; the bound drops both and keeps *Propionibacterium*, so one species shows
the bound separating a true prior from two false ones.

83 of the 292 synonym-class prior-genus claims are retained; 209 are excluded — 161 for a
different family, 36 with no prokaryotic genus record under the name, 10 resolving to a rank
other than genus, 1 ambiguous, 1 on a species with no NCBI family. The bound acts per pair, not
per genus: *Micrococcus* is retained for *Rothia mucilaginosa* (both Micrococcaceae) and excluded
for *Veillonella*.

**Which name classes count no longer needs deciding.** The bound was applied to `<Synonym>` alone,
to `<Synonym>`+`<Name>`, and to all three classes including `<Includes>`. All three give
76/17/140/28/4. The class-scope question dissolves rather than being chosen.

**The 1980 Approved Lists cross-check does not corroborate the family bound — it disagrees in
both directions.** Over the 292 claims: 67 retained by both, 121 excluded by both, **88 kept by
the date rule and dropped by the family bound**, 16 the reverse. The date rule excludes the 1898
names as the project lead expected, but it does not touch the bulk of the wastebasket, because
the wastebasket genera were validly published and are themselves on the Approved Lists:
*Bacteroides* (22 claims across 16 families), *Eubacterium* (19 across 8), *Clostridium* (14
across 6). It lands at 84/26/145/28/4, close to the unbounded reading, not to the family bound.
The two are not substitutes, and the date is reported here as a measured contrast rather than as
support.

**Family-level movement (the soft spot the project lead flagged): checked, does not apply.** No
former Leuconostocaceae genus — *Leuconostoc*, *Weissella*, *Oenococcus*, *Fructobacillus*,
*Convivina* — appears anywhere in the crosswalk, in any name class. The 2020 revision reaches
this set only through the *Lactobacillus* genus split, which is a within-family split and is
retained: *Lacticaseibacillus rhamnosus*, *Ligilactobacillus ruminis*, *Limosilactobacillus
vaginalis*. Four *Lactobacillus* priors are excluded as cross-family, including *Lactobacillus
rogosae*, whose current genus is *Lachnospira* (Lachnospiraceae) — a cross-family correction, not
a split. The bound is still evaluated on one version of the family boundaries (D44's), and that
version dependence is real even though no pair in this set is affected by it.

**One residual ambiguity, with no effect.** *Rhodococcus* has two prokaryotic genus records —
taxid 1827 (*Rhodococcus*, Nocardiaceae) and taxid 102231 (*Gloeocapsa*, Chroococcidiopsidaceae,
which carries *Rhodococcus* as a name). The resolver records both and assigns no family rather
than choosing. It is a prior genus on one species only, *Dietzia maris* (Dietziaceae), and
neither candidate family matches, so the claim is excluded either way and no count changes.

**Three resolution defects found and fixed before these numbers were computed**, each by checking
output rather than by reasoning: cross-kingdom homonyms (`Bacillus` returned a stick insect,
`Rothia` an insect, `Kingella` a plant — 11 names); within-bacteria homonyms surviving a
`Bacteria[Subtree]` filter (`Rhodococcus`); and the Datasets name endpoint answering with
eukaryotes (`Sphaerophorus` a fungus, `Spironema` a protist). *Rothia*, *Kingella* and *Centipeda*
are real oral genera, so these were not cosmetic — a homonym's family silently excludes a prior
genus the bound should retain. `resolve_genus_families.py` now fetches every candidate, keeps only
prokaryotic ones, and assigns a family only when exactly one has genus rank.

---

## Q19 — D44 declares eHOMD v4.2 for oral but does not say what it governs, and it conflicts with NCBI on 14 genera

**Raised:** 24 November 2026, A3.2.
**Evidence:** `results/a3_2_taxonomy_crosswalk.md` §3.4, `results/taxonomy_crosswalk.tsv`,
`results/oral_ehomd_mapping.csv`.
**Blocks:** oral panel membership. Does not block A3.1 extraction.

D44 declares "NCBI taxonomy as retrieved 24 Nov 2026, with eHOMD v4.2 for oral" as the
reference-side version. It does not say which source governs **genus assignment** for oral, and
the two disagree on 14 of the 222 oral labels. Each disagreement is a genus, so each moves panel
membership.

The conflicts run in **both directions**, so neither source is the conservative choice:

- eHOMD ahead of NCBI (6): *Actinomyces* sp. oral taxon 180 and 181 → *Schaalia*;
  *Prevotella* sp. oral taxon 299 → *Hoylesella*; *Actinobaculum* sp. oral taxon 183 →
  *Peptidiphaga*; *Leptotrichia* sp. oral taxon 212 and 215 → *Pseudoleptotrichia*.
- NCBI ahead of eHOMD (6): *Haemophilus parainfluenzae* → *Parahaemophilus*;
  *H. parahaemolyticus*, *H. paraphrohaemolyticus*, *H. sputorum* → *Pseudohaemophilus*;
  *Selenomonas flueggei* and *S. noxia* → *Centipeda*.
- Two are family-level placeholders where eHOMD uses a bracketed genus group
  (*Bacteroidetes* oral taxon 274, *Lachnospiraceae* bacterium oral taxon 096).

A second count, separate from the conflicts: **133 of the 222 oral labels have an eHOMD v4.2
mapping and 89 do not** — the declared oral source covers 59.9% of the oral frame.

Note the interaction with Q18: *Actinomyces*/*Schaalia* is one of the two hand-identified pairs
that reproduce D46's oral 137 → 138. Whichever source governs oral genus changes what that pair
means.

**Options.**

| | Option |
| --- | --- |
| a | NCBI governs genus everywhere; eHOMD is used for reference depth only, and its genus column is carried as a flag |
| b | eHOMD governs genus for oral where it has a mapping; NCBI governs the 89 it does not cover |
| c | Union of both, consistent with whatever Q18 decides for prior circumscriptions |

**Status:** **RESOLVED by the project lead, 24 November 2026 — option (c), union across sources,
subject to Q18's family bound.**

Reasoning as given: union across sources for the same reason the union runs across versions.
"Neither source is conservative" dissolves once you stop choosing — take the union of congener
relations from eHOMD and NCBI, subject to the same family bound. That is D46's existing principle
applied one level out, it cannot remove a confuser, and it means the 14 disagreements need no
adjudication. The 89 oral labels with no eHOMD mapping simply contribute nothing from that source
and are covered by NCBI. It also stops Q18 and Q19 interacting: the family bound applies to the
unioned relation set however it was assembled.

**Measured** (`results/a3_2/family_bound.py`, scope `bound_all_plus_ehomd`; eHOMD families taken
from the Family column of `results/ehomd/HOMD_taxon_table_v4.2.csv`, v4.2 as declared in D44):
the union **changes no count in any habitat**. Oral is 140 with it and 140 without it; all five
habitats are identical. 13 of the 14 disagreements are within-family and so survive the bound;
the fourteenth, *Bacteroidetes* oral taxon 274, is on a row with no NCBI family, so the bound
cannot evaluate it and it contributes nothing. The eHOMD genus is in every case either already
the label genus or already a congener by another route.

So the union is free here: it costs nothing, removes the need to adjudicate 14 conflicts, and the
adjudication that was avoided would not have moved a number in this frame either. That last point
is a measurement on the current frame, not a guarantee about future frames.

---

## Q20 — Two habitat panel rows are genus-level entries in a species column

**Raised:** 24 November 2026, A3.2.
**Evidence:** `results/taxonomy_crosswalk.tsv`, rows `genus:Enterobacter` and
`genus:Streptococcus`; `results/a3_2_taxonomy_crosswalk.md` §3.1.

Two of the 488 labels are not species:

| label | habitat | prevalence |
| --- | --- | ---: |
| `genus:Enterobacter` | infant_gut | 0.127994 |
| `genus:Streptococcus` | oral | **0.547258** |
| `genus:Streptococcus` | adult_gut | 0.135929 |
| `genus:Streptococcus` | skin | 0.107143 |

Under the current naming rule the first token is the whole string, so neither matches any
congener and neither contributes a panel. Only the oral row clears the 0.25 cut, at 0.547, where
*Streptococcus* panels are a large share of the frame. The other three sit below the cut and
affect nothing at k = 7.

A third label, *Ruminococcus bicirculans*, is a genuine species name that neither NCBI endpoint
carries. It is unresolved, not malformed, and is listed here only so all three gaps sit together.

**Options.**

| | Option |
| --- | --- |
| a | Drop the two genus-level rows from the habitat panels and record the exclusion |
| b | Keep them and treat them as genus-level units, which changes the analysis unit for those rows and engages D45 |
| c | Keep them as they are, contributing no panel, and state that in the methods |

**What the agent may not do:** removing or reinterpreting a row changes panel membership and the
sampling frame. Nothing has been changed; all three labels are in the crosswalk with flags.

**Status:** **RESOLVED by the project lead, 24 November 2026 — option (a), drop the two rows, and
record what the oral one implies rather than only that it was dropped.**

Reasoning as given: a genus-level *Streptococcus* entry at 0.547 prevalence means more than half
of oral samples carry *Streptococcus* the profiler could not resolve to species. It contributes
no panel member, so dropping it is right and changes no number. But it is evidence that oral
neighbour sets may under-represent *Streptococcus* specifically — a large genus of closely
related oral species, in the one habitat that refuses. That points toward oral's situation being
**worse than measured, not better** — the direction that matters least for the verdict and most
for the paper's honesty. It is to be noted beside the oral result, not only in the exclusion log.

**Implemented** as an exclusion at the point of use, not as a deletion: `EXCLUDED_LABELS` in
`results/a3_2/family_bound.py`. `habitat_panels/*.tsv` is left intact so it stays the record of
what the profiler emitted, and the two rows remain in `results/taxonomy_crosswalk.tsv` flagged.
Confirmed to change no count: oral is 140 with and without the exclusion, because neither label
matched any congener under any scope.

*Ruminococcus bicirculans* is unchanged and still unresolved — a real species name neither NCBI
endpoint carries. It is not covered by this resolution.

---

## Q21 — Stage 3 needs a per-species cap on assemblies, and the distribution is extreme

**Raised:** 24 November 2026, from the A3.1 assembly census.
**Blocks:** A3.1's manifest, and through it every downstream reference count.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Choosing or changing a threshold,
tolerance, cutoff, or sample size" is on the never-decide list. A cap is a sample size.

**Evidence.** Unit of analysis: one species, identified by taxid. Frame: the 483 distinct taxids
behind the 488 habitat panel labels at the 0.25 cut. n = 483. Source:
`results/a3_1/assembly_census.tsv`, from NCBI Datasets v2 `dataset_report` with
`assembly_source=refseq`, retrieved 24 November 2026. Full write-up:
`results/a3_1/assembly_census.md`.

| level | species at 0 | median | 90th pct | max | total |
| --- | ---: | ---: | ---: | ---: | ---: |
| complete genome | 174 | 1 | 28 | 5,597 | 17,596 |
| complete or chromosome | 165 | 2 | 31 | 6,070 | 19,320 |
| any assembly level | 46 | 23 | 239 | 54,663 | 169,727 |

The ten largest species hold 8,282 of the 17,596 complete genomes, 47% of the total.
*Escherichia coli* alone holds 5,597. The median species holds one.

An uncapped manifest at complete-genome level is 17,596 assemblies in which a single species
supplies nearly a third, so what the reference layer measures about a deep species is
overwhelmingly a statement about that species' sequencing history rather than its diversity.

**Precedent, not a recommendation.** A1.7 used `MAX_PER_SPECIES = 40` for 16S copy extraction
(`results/a1_7/fetch_16s_copies.py`). Whether Stage 3 inherits that figure is open; it was
chosen for a different purpose on a different frame.

**Options.**

| | Option | Consequence |
| --- | --- | --- |
| a | Inherit A1.7's 40 | One figure across the project. At complete-genome level 40 caps 37 of 483 species and the manifest falls from 17,596 to 3,169; at complete-or-chromosome it caps 41 and falls from 19,320 to 3,303 |
| b | Set a different cap, declared for Stage 3 | Needs a basis of its own |
| c | No cap, complete-genome level only | 17,596 assemblies, *E. coli* at 32% of them |
| d | Cap by habitat rather than by species | Balances the frame the verdict is computed on, at the cost of a species appearing at different depths in different habitats |

Whatever is chosen, **how** assemblies are selected within the cap is a second question that
follows from it and is not asked here.

**Status:** **RESOLVED by the project lead, 25 November 2026 — the feature route with no per-species cap, and a boundary-audit sample of one species per genus, N = 135.**

Written as **D63**. Measured: `*_rna_from_genomic.fna.gz` is 6,983 bytes against 1,533,562 for
the whole assembly on `GCF_000012825.1`, a factor of 220, so the feature route is of order 123 MB
against 26 GB over 17,596 assemblies and *E. coli*'s 5,597 becomes parsing.

**The cap moved rather than vanishing.** The §3.1 boundary audit cannot run on feature files —
they hold the extracted feature with no flanking sequence, and all seven 16S copies in the
measured assembly are exactly 1,528 nt — so it needs whole assemblies, and that sample is where
the sample-size decision landed. N = 135 is **derived**: 309 of 483 panel species have at least
one complete RefSeq genome and those 309 fall in 135 distinct genera (174 over all 483; 64
families). Genus stratification because annotation behaviour varies by clade, which is what the
audit tests. Family-level, N = 64, is held in reserve. The frequency spectrum the unseen-mass
work reads comes from the uncapped feature route, so truncation is not at stake in the sample.

---

## Q22 — Two pairs of panel labels resolve to one taxid each, inside one habitat

**Raised:** 24 November 2026, from the A3.1 assembly census.
**Blocks:** nothing immediately; the manifest can be built either way. It binds on any
resolvability verdict involving these four labels.
**Why it is a decision, not implementation:** panel membership. `CLAUDE.md` — "Choosing which
sampling frame a result is computed on" is on the never-decide list, and these labels are in the
frame.

**Evidence.** 485 panel labels carry a taxid; they resolve to 483 distinct taxids. Source:
`results/taxonomy_crosswalk.tsv`, NCBI version retrieved 24 November 2026 under D44.

| labels | taxid | NCBI name | habitat |
| --- | ---: | --- | --- |
| `Adlercreutzia equolifaciens`, `Adlercreutzia equolifaciens_1` | 446660 | *Adlercreutzia equolifaciens* | adult_gut |
| `Micrococcus aloeverae`, `Micrococcus luteus` | 1270 | *Micrococcus luteus* | skin |

The first is MetaPhlAn's SGB suffix — two clades the profiler distinguishes that NCBI treats as
one species. The second is a reclassification; the name *Micrococcus aloeverae* resolves to
taxid 1270.

**Why it matters.** Both collisions are within a single habitat, so in each case the two labels
are each other's congener in the panel while sharing one reference set. The reference layer is
keyed on taxid, so both members of the pair would draw identical sequences. A resolvability
question posed between two labels backed by the same reference sequences cannot be answered by
any amount of reference data, and the engine would be asked it.

This is also a small instance of the thesis: the two declared taxonomy versions of D44 disagree
about how many organisms are present, and the disagreement is not symmetric — the profiler
splits where the reference merges.

**Options.**

| | Option | Consequence |
| --- | --- | --- |
| a | Merge each pair to one panel member | Panel counts fall by 2. Honest about what the reference can distinguish, and loses the profiler's distinction |
| b | Keep both and let the engine return "not resolvable" | Reports the limit rather than hiding it. Costs two guaranteed refusals that are not about reference depth |
| c | Keep both and flag the pair as a distinct outcome | Needs a new first-class value beside `no_product` and the rest, which is a method change |
| d | Drop the suffixed or synonymous label | Panel counts fall by 2, and the record of what the profiler emitted no longer matches the panel |

**Status:** **RESOLVED by the project lead, 25 November 2026 — option (b), keep both labels and return `not_resolvable` with a distinct reason.**

Written as **D65**. `abstain()`'s three verdicts are unchanged, so this is not a method change;
what is added is a reason value, *the declared reference source holds one taxon for both labels*.
Such refusals are **excluded from D60's error-among-refusals denominator** and reported as a
count.

**Lumping under a generalisation of D45 is unavailable, not merely undesirable.** D45 keys on the
prevalence source being the coarser one, so one prevalence number already covered both labels.
Here the prevalence source is the finer one: there are two prevalence numbers and prevalence is a
share of samples, which does not add. Combining them needs co-occurrence data this project does
not have. Both pairs sit near the 0.25 cut, so an undefined combination step could move panel
membership.

A draft decision generalising D45 to a merge rule was written earlier the same day and has been
**dropped rather than rewritten**.

---

## Q23 — A3.1 requires a second 16S extraction method, and every candidate is a new dependency

**Raised:** 24 November 2026, reading implementation plan §3.1 against the package's fixed
imports.
**Blocks:** A3.1's boundary-accuracy audit. The primary extraction is unaffected and can proceed.
**Why it is a decision, not implementation:** `CLAUDE.md` — "New dependencies require an
`OPEN_QUESTIONS.md` entry first", and "Adding, removing, or substituting a method, model,
baseline, or dependency" is on the never-decide list.

**What the plan requires.** Stage 3.1 specifies 16S extraction by **one locked method** plus a
**second method** used to audit boundary accuracy, with the §6.4 QC screen applied after.

**The primary method needs nothing new.** A1.7 already extracts 16S from RefSeq's own
`*_rna_from_genomic.fna.gz`, keeping records annotated as 16S ribosomal RNA
(`results/a1_7/fetch_16s_copies.py`). That is NCBI's annotation, from the declared source, and it
adds no dependency.

**Every candidate second method is external.** The audit has to disagree with the primary to be
worth running, so it cannot be the same annotation read twice.

| | Candidate | What it adds |
| --- | --- | --- |
| a | `barrnap` | External binary, HMM-based. Fast, widely used, reports boundaries directly |
| b | `cmsearch` with the Rfam RF00177 covariance model | External binary plus a model file. The most accurate boundary caller of the three and the slowest |
| c | `V-Xtractor` | External Perl tool, oriented to variable regions rather than whole-SSU boundaries |
| d | A second NCBI annotation source rather than a caller | No binary, but it is not an independent method and would not audit what the plan asks |

All of a, b and c are external binaries, not R packages, so none enters `Imports`. The question
is whether the project takes an external tool dependency at all, and if so which.

**Status:** **RESOLVED by the project lead, 25 November 2026 — option (a), `barrnap`, with `cmsearch`/RF00177 rejected on measured grounds.**

Written as **D64**. Every 16S record in `GCF_000012825.1` carries `db_xref=RFAM:RF00177` — the
same Rfam covariance model — so **NCBI's annotation pipeline already used it**, and running
`cmsearch` with RF00177 would audit this pipeline's application of that model rather than provide
an independent call. `barrnap` uses its own HMMs. V-Xtractor targets variable regions rather than
whole-SSU boundaries.

This reversed the project lead's own recommendation, which named `cmsearch`/Rfam from its
reputation as the reference standard. **The generalisable lesson is recorded in the decision and
goes in the methods: the independence of a validation method must be established rather than
assumed from its reputation** — RF00177's authority is precisely what got it into the primary
annotation, and a reviewer will make the same assumption.

`barrnap` is an external binary, not an R package, so the package's `Imports` are untouched.

---

## Q24 — D13 does not say whether its 10% is a pooled rate or a per-depth rate, and the answer decides whether the shipped rule clears it

**Raised:** 25 November 2026, computing the per-depth split of the figures the decision batch is
about to write down.
**Blocks:** D58's statement that the shipped rule clears D13, and Q16's confirmation of 13.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Changing an estimand, endpoint, unit
of analysis, or evaluation regime" is on the never-decide list. This asks which unit D13 was
always in.

### The gap

D13 declares "the maximum acceptable rate of wrong 'resolvable' verdicts is 10%" and derives a
reference depth of 12.4 from a five-depth error curve. **It does not name the unit the 10% is
measured over.** Both readings are available in the text and they disagree about the shipped
rule.

### The measurement

Unit of analysis: the (block, span, depth, replicate) draw. Frame: 140 cells, 20 blocks × 7
spans, target-only subsampling at 20 depths from 2 to 125, 100 replicates, 240,400 draws.
Margins fitted leave-one-block-out, so every figure is out of sample. Source:
`results/unseen_mass_calibrated.py`, re-run read-only on 25 November 2026 from a scratch copy;
the pooled figures reproduced exactly.

| reading | figure for fixed T = 13 | against D13's 10% |
| --- | ---: | --- |
| pooled over all depths | **5.50%** (n = 83,107 "resolvable" calls) | clears, by 4.5 points |
| at depth 13, the threshold the rule uses | **9.80%** (n = 10,388 calls, 140 cells × 100 reps) | **inconclusive** |
| at depth 15 | 9.09% (n = 10,280) | inconclusive |
| at depth 20 | 7.01% (n = 10,009) | clears |

**The 9.80% figure cannot be declared to clear 10% and must not be reported as doing so.** The
140 cells at that depth carry 100 replicates each, so the effective number of independent
observations is of order 140, not 10,388, and the gap to the limit is 0.2 points. Q15 already
records that the margin's own sampling error is uncorrected. This is a null result: the interval
around 9.80% spans 10%, and the honest statement is that the frame cannot resolve which side of
D13 the rule sits on at its own threshold depth.

### A second fact the per-depth split makes visible

**At depths 2 to 12 the fixed rule abstains on 100% of draws.** It issues no verdict at all
below 13. Above 13 its figures are *identical* to the naive rule's at every depth — 3.60% and
9.80% at depth 13, 17.17% and 3.80% at depth 50, and so on down the table.

The fixed rule therefore has **no accuracy mechanism above its threshold**. Its entire
improvement over naive on the primary branch — 5.50% against 10.36% pooled — comes from
declining to answer the low depths where naive is wrong 15% to 19% of the time. That is correct
behaviour and not a defect. But it means the rule's pooled 5.50% is a statement about *which
depths it answers*, not about how well it answers them, and a pooled reading of D13 credits the
rule for abstentions.

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | D13's 10% is pooled over the declared frame | The shipped rule clears at 5.50%. Records that the figure is partly earned by abstention, and that depth 13 sits at 9.80% inside it |
| b | D13's 10% is per depth, at every depth the rule answers | Depth 13 is inconclusive against the limit and must be reported as such. May require a higher threshold, which is a new tolerance decision, not this one |
| c | D13's 10% is per depth, and the rule must clear it at the shallowest depth it answers | The strictest reading. Same inconclusive result at depth 13, and it makes the threshold's own value the thing under test |
| d | Declare the unit and recompute the five-depth curve D13 was derived from in that unit | The only option that checks whether 12.4 itself was computed in the unit now declared |

Option (d) is the only one that tests D13's own derivation rather than only its application.

**Status:** **RESOLVED by the project lead, 25 November 2026 — option (d), resolving to **per depth**.**

Written as **D59**. This declares what D13 already was rather than choosing between two readings:
a five-depth curve with depth on x and error rate on y is a per-depth object by construction, so
reading 10% off it at depth 12.4 is a statement about the error rate *at* a depth. The pooled
reading is the novel one.

At the project lead's direction the decision states **why the per-depth form is the stronger
claim and belongs in the paper as a selling point**: a pooled guarantee of 10% is compatible with
a stratum at 30% hidden behind a comfortable average, while a per-depth guarantee says no stratum
exceeds tolerance. **The pooled figure is also reported descriptively** — 5.50% — because a user
asking how often the tool is wrong means that number and withholding it reads as evasion.

The measurement: error on the resolvable branch is monotone decreasing from 9.80% at depth 13 to
0.50% at 125, so the rule's worst answered depth is its own threshold, and a threshold derived as
the depth where error equals the tolerance will always sit at the tolerance there. **9.80% at
depth 13 is the signature of a correctly derived threshold, not a defect.** The required sentence
is "at the tolerance at its threshold depth, below it at every greater depth"; "clears D13" is
forbidden, since the 0.2-point margin rests on an effective n of order 140 cells and the interval
spans 10%.

D13's curve putting 10% at 12.4 against the measured 9.80% at 13 is recorded as **consistency,
explicitly not corroboration** — two computations on the same `gLM-screened` data agreeing is a
check on arithmetic, not a second source.

---

## Addendum to Q21 and Q23 — measured, 25 November 2026

The project lead asked whether A3.1 fetches rRNA features from existing RefSeq annotation or
whole assemblies, noting that the answer decides whether Q21's cap is load-bearing. Measured on
`GCF_000012825.1` (*Phocaeicola vulgatus*, taxid 821), the first complete RefSeq assembly the
endpoint returns:

| file | size | what it contains |
| --- | ---: | --- |
| `*_rna_from_genomic.fna.gz` | **6,983 bytes** | 108 annotated RNA features, of which 7 are 16S, every one 1,528 nt |
| `*_genomic.fna.gz` | **1,533,562 bytes** | the whole assembly |

A factor of **220**. Projected over the census at complete-genome level, n = 483 species, 17,596
assemblies (`results/a3_1/assembly_census.tsv`): the feature route is of order **123 MB** and the
whole-assembly route of order **26 GB**. *Escherichia coli* alone is 39 MB against 8.6 GB.

**So the project lead's reading is confirmed for the primary extraction: on the feature route
Q21's cap is moot, and 5,597 *E. coli* assemblies are parsing rather than a sample-size
problem.** The cap question does not disappear, though — it moves, and it gets smaller. Two
findings bear on this.

**1. The boundary audit cannot run on the feature route.** Implementation plan §3.1 requires a
second method to audit boundary accuracy. The feature file contains the extracted feature and
nothing else — `location=complement(346721..348248)` records where it came from, but the flanking
sequence is absent, so a second caller has no sequence on which to call a different boundary. All
seven 16S copies in the measured assembly are exactly 1,528 nt, so the feature file cannot even
exhibit boundary variation. **A boundary audit therefore needs whole assemblies for whatever
subset it runs on, and the size of that subset is the cap decision — on a sample, not on 17,596.**

**2. Q23's option (b) is not an independent method.** Every 16S record in the measured file
carries `db_xref=RFAM:RF00177` — the same Rfam covariance model Q23 lists for `cmsearch`. NCBI's
annotation pipeline already used it. Running `cmsearch` with RF00177 would re-run the model that
produced the annotation, so it would audit this pipeline's application of that model rather than
provide an independent call. `barrnap` uses its own HMMs and remains independent. This does not
remove option (b), but it changes what option (b) measures, and the entry as written overstated
its independence.

Neither point is decided here. Both are recorded so the choice is made against them.

---

## Q25 — The shipped primer table's schema does not match the loader that reads it

**Raised:** 25 November 2026, wiring `assays extract` in A2.9.
**Blocks:** `regioneer assays extract` against the shipped table. It does not block the verb,
which works on any table matching the declared schema.
**Why it is a decision, not implementation:** it is a change to a declared data contract — one
of the two has to move, and which one changes what every future primer file must look like.

**The mismatch.** `primer_columns()` in `R/primers.R` declares
`name, direction, sequence, citation, intended_domain, expected_span, platform` — one oligo per
row, with its direction. `tests/testthat/test-primers.R` fixes that schema in three tests and
`primers_load()` enforces it.

The shipped `inst/extdata/primers.tsv` has a different header:
`name, forward, reverse, citation, intended_domain, expected_span, platform` — one assay per row,
with both oligos. `primers_load()` cannot read it, failing with "missing columns: name,
direction, sequence, …" before it reaches any data.

The file also carries **no data rows**. Its only content is a comment line recording that A2.1
created it empty and A2.3 would populate it, verifying every oligo against its primary record.
A2.3 implemented `primers.R` but did not populate the table.

**Two consequences, neither of them urgent.**

1. `regioneer assays extract --primers inst/extdata/primers.tsv` cannot run. It runs correctly on
   a table matching the declared schema, which is what `test-cli.R` exercises.
2. Nothing in the package currently depends on the shipped file's contents, so no number is
   wrong because of this. It is a gap, not an error in a result.

**A related finding, resolved without a decision.** Pairing oligos into assays cannot key on
`name`: `primers_load()` refuses a name that maps to more than one sequence, so a forward and a
reverse can never share one, and the fixture names them individually (`515F`, `806R`) with
`expected_span = "V4"` shared. `expected_span` is the only field that groups oligos into an
amplicon, so it is the pairing key and the assay's name. That is forced by the schema rather than
chosen, so it needed no entry — it is recorded here because it is the reason option (b) below is
not simply "make the file match".

**Options.**

| | Option | Consequence |
| --- | --- | --- |
| a | Rewrite `inst/extdata/primers.tsv` to the declared one-oligo-per-row schema and populate it under A2.3's verification rule | The loader and its tests are unchanged. Every oligo needs its primary record checked, which is the work A2.3 deferred |
| b | Change `primer_columns()` to the file's one-assay-per-row schema | Simpler files, but it drops `direction` and the per-oligo uniqueness rule, and it breaks three passing tests and the degeneracy-per-oligo calculation |
| c | Keep both: the file's schema as a convenience form, converted on load | Two schemas to document and verify; the thing a freeze exists to prevent |

Option (a) preserves what is already tested and leaves the outstanding work where A2.3 left it.

**Status:** **RESOLVED by the project lead, 25 November 2026 — neither shipped schema. Normalise
into two tables.**

> `oligos.tsv`, one row per primer: name, direction, sequence, citation, degeneracy.
> `assays.tsv`, one row per assay: assay name, forward name, reverse name, expected span,
> read layout.

Written as **D68**. Reasoning as given: both options on the table had a defect the other avoids,
and the split removes both.

- **Wide** (`name, forward, reverse`) duplicates a sequence wherever an oligo is reused. 515F
  pairs with 806R and with others, so its sequence would sit in several rows and a typo in one
  copy diverges silently.
- **Long** (`name, direction, sequence`) forces pairing through `expected_span`, which is exactly
  why a span with two forward oligos had to be reported as an ambiguity rather than resolved:
  **the format cannot express which forward belongs to which reverse.**

Naming both oligos explicitly in the assay row makes pairing a **reference rather than an
inference**, and two forward variants for one span becomes two ordinary assay rows.

**Scheduled after the A3.1 extraction, deliberately.** The table has no data rows, so this costs
nothing today and becomes expensive once primers are populated. It is not on the critical path to
the five-habitat run and must not compete with the extraction for attention.

*What changes when it lands.* `cli_assays_from_primers()` in `R/cli.R` becomes a join on the two
tables rather than a grouping on `expected_span`, and its "2 forward oligos for one span" refusal
is deleted rather than kept — under the new form that case is representable, so refusing it would
be wrong.

---

## Q26 — `ispcr()` aborts the whole run on one ambiguous template base, and real reference data contains them

**Raised:** 25 November 2026, running the engine end to end on A3.1's extracted sequences for the
first time.
**Blocks:** nothing now — the protocol section 6.4 screen in `build_manifest.py` removes the
trigger before the store is built. It binds on any path that reaches the engine without passing
through that screen.
**Why it is a decision, not implementation:** the abort is deliberate, with its rationale in the
error message, and `CLAUDE.md` puts the first-class failure vocabulary and "adding, removing, or
substituting a method" on the never-decide list.

### What happened

`iupac_matches()` in `R/primers.R` raises *"The target contains a non-concrete base. An ambiguous
template base is not evidence and is never matched as a wildcard."* The intent is right and is
not in question: an `N` in a reference sequence must not match a primer base. The behaviour is
what is in question — it **aborts** rather than returning no match, so one unresolved base
anywhere in the store ends the entire `resolve()` call.

### The measurement

Unit: one (panel label, 16S copy) row. Frame: the partial A3.1 store as of 25 November 2026,
73 panel labels. Source: `results/a3_1/reference_store.tsv.gz`.

| quantity | value |
| --- | ---: |
| store rows | 5,168 |
| rows carrying any non-ACGT base | **5 (0.10%)** |
| rows outside 1,200–1,800 nt | 1 (0.02%) |
| species with at least one affected row | **2 of 73** |

The characters seen were `N` (10 occurrences), `S` (2), `Y` (2), `R` (1), `K` (1).

**One ambiguous base in one of 596 *Bifidobacterium longum* sequences aborted a 1,835-sequence,
five-species panel.** The failure mode is disproportionate to the input: 0.1% bad data stops
100% of the run, and the error names the sequence content rather than the sequence, so the caller
is not told which row to look at.

### Why the screen is not a complete answer

Protocol section 6.4 screens unresolved bases, and applying it at the store boundary removes the
trigger for this path. It does not change the engine. A user-supplied store, a store built by a
different route, or a future tier B of curated full-length references would hit the same wall, and
the project's own code rule is that amplification and read-layout failures are first-class values
rather than aborts.

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | Add a first-class failure value, e.g. `ambiguous_template`, and return it for that row | Matches the existing treatment of `no_product` and the rest. One row's problem stays one row's problem. Adds a value to a declared vocabulary |
| b | Return no match and let the row fall out as `no_product` | No new vocabulary, but it conflates "the primer does not bind here" with "the reference cannot be read", which are different facts |
| c | Keep the abort and rely on section 6.4 upstream | Correct for every path that goes through `build_manifest.py` and silently fragile for every path that does not |
| d | Abort, but name the offending row and position | Keeps the strict stance and makes it actionable. Does not make the engine usable on unscreened data |

Option (a) is the one consistent with how this project already treats assay failures.

**Status:** **RESOLVED by the project lead, 25 November 2026 — option (a), a first-class
`ambiguous_template` value.** Consistent with `no_product` and the rest, and on the stated
principle that a screen which silently removes its failures cannot be audited.

**The project lead also asked a question option (a) does not settle, and it has been measured.**
Where the ambiguous bases fall decides whether this is one issue or two. It is two — see **Q27**.
`ambiguous_template` covers a base that blocks primer matching. A base inside the amplicon makes
the haplotype itself partly unknown, which is a collision-calculation problem rather than a PCR
one, and needs its own treatment.

---

## Q27 — An ambiguous base inside the amplicon makes the haplotype partly unknown, which is a collision problem and not a PCR one

**Raised:** 25 November 2026, at the project lead's direction, measuring where the ambiguous
bases of Q26 actually fall.
**Blocks:** nothing now. The section 6.4 screen excludes every affected sequence from the store.
It binds if that screen is ever relaxed, and it decides what a tier B of curated full-length
references may admit.
**Why it is a decision, not implementation:** it adds a value to the declared first-class
failure vocabulary and changes what enters the haplotype set, which is a frame question.

### The argument, as the project lead put it

> A sequence whose amplicon contains an `N` cannot be said to collide or not collide with
> another; it does both and neither depending on the base.

Q26's `ambiguous_template` is about a primer failing to bind. This is a different fact: the
amplicon is recovered, its length is right, and its **identity is partly unknown**. A haplotype
is an exact sequence, so a haplotype with an unresolved base is not one haplotype — it is a set
of them, and collision is undefined over a set.

### The measurement

Unit: one ambiguous base. Frame: the 8 sequences the section 6.4 screen excluded from the partial
A3.1 store, 25 November 2026. n = 18 ambiguous bases over 7 sequences, one of the 8 having been
excluded on length alone. Source: `results/a3_1/ambiguous_base_positions.json`.

Coordinates are given against two anchors derived empirically from the store rather than quoted
from a reference numbering: the 15-mers `GTGCCAGCAGCCGCG` and `AAGTCGTAACAAGGT`, each present in
at least 99% of a 481-sequence stratified sample drawn at up to 5 sequences per species across
101 panel labels. The first is the non-degenerate core of the V4 forward site.

| where the base falls | n |
| --- | ---: |
| upstream of the V4 forward anchor | **8** |
| **inside the amplified body** | **5** |
| unclassified, 5' anchor absent in that sequence | 2 |
| unclassified, 3' anchor absent in that sequence | 3 |

**So it is two issues, not one.** The five inside the body:

| species | accession | copy | position | offset from 5' anchor | % of length |
| --- | --- | ---: | --- | ---: | ---: |
| *Corynebacterium singulare* | GCF_000833575.1 | 1 | 1115 `R` | +623 | 73% |
| *Aggregatibacter actinomycetemcomitans* | GCF_000604045.1 | 3 | 871 `N` | +352 | 56% |
| *A. actinomycetemcomitans* | GCF_000604045.1 | 3 | 872 `N` | +353 | 56% |
| *A. actinomycetemcomitans* | GCF_000604045.1 | 3 | 873 `N` | +354 | 56% |
| *A. actinomycetemcomitans* | GCF_000604045.1 | 3 | 1028 `N` | +509 | 67% |

The eight upstream ones are *Clostridium perfringens* at 134, and *Bifidobacterium longum* at 229
to 239 — six unresolved bases in a seven-base run, which is a sequencing artefact rather than
genuine ambiguity. Those would be outside a V4 amplicon and inside a V3–V4 one, so even the
upstream group is assay-dependent rather than safely ignorable.

**Five of the 18 cannot be classified at all**, because the anchor itself is absent from that
sequence. That is its own small finding: two *A. actinomycetemcomitans* copies lack the
near-universal V4 forward site, while two other copies of the same assembly carry it.

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | A distinct first-class value, e.g. `ambiguous_insert`, and exclude the sequence from the haplotype set | Says the honest thing: the amplicon was recovered and cannot be used as a haplotype. Excluded with a record, not dropped |
| b | Carry it into the haplotype set as an exact string, `N` included | Treats `N` as a 21st base. Two sequences differing only at an `N` would read as distinct haplotypes, understating collision |
| c | Expand it into every haplotype it could be | A sequence with 4 `N`s becomes 256 haplotypes, and the ceiling's unit of analysis stops being one copy |
| d | Keep it out of the store by the section 6.4 screen only, and say nothing further | What happens today. Correct for this path and silent for any other |

Option (a) is the one consistent with Q26's resolution and with how this project treats assay
failures. It is also the one that keeps the ceiling's unit intact.

**Status:** **RESOLVED by the project lead, 26 November 2026 — none of the four listed options
exactly; a possible collision counts as a collision, and the row is flagged.**

The project lead's reasoning: "does it collide" has three answers for a sequence with an
ambiguous base in its amplicon — definitely, possibly, definitely not — and "possibly" must not
be scored as "no," which is what excluding the sequence (option a, and the status quo, option d)
actually does: it removes a sequence that might have shown a collision from both numerator and
denominator, optimistic in a less visible way than scoring it a flat non-collision would be
(option b). Full enumeration (option c) was rejected for the reason already recorded — it breaks
the ceiling's one-copy unit — but its *comparison* logic is what the decision keeps: a sequence is
scored as colliding if **any** haplotype compatible with its ambiguous base(s) matches a neighbour
haplotype, while the sequence itself stays one row, one copy, flagged rather than multiplied.

At 18 ambiguous bases across 7 sequences in 5,168 rows this moves almost nothing, so the
conservative reading is taken deliberately rather than tuned for effect.

**Not yet implemented.** This decision is recorded; applying it is separate follow-on work, not
done in this pass, consistent with "Blocks: nothing now" above: the section 6.4 screen currently
excludes all 7 of these sequences from the store before the question can even arise, so applying
the decision requires (1) admitting a correctly-sized sequence with an ambiguous base past that
screen rather than excluding it, and (2) adding the any-compatible-haplotype-collides test to the
collision-building step, with a new flag column (e.g. `possible_collision`) so a reader can see
which rows a verdict rests on one. Neither screen relaxation nor the new test has been written.

---

## Q28 — D65 is unreachable in code: the reference store's uniqueness key and declared unit forbid what D65 requires

**Raised:** 25 November 2026, building the observation cache for the five-habitat run.
**Blocks:** 6 of 265 panels — every panel D65 was written for. Nothing else.
**Why it is a decision, not implementation:** it changes a declared data contract and the
declared unit of analysis of the reference store. `CLAUDE.md` — "Changing an estimand, endpoint,
unit of analysis, or evaluation regime" is on the never-decide list.

### The conflict

**D65** keeps both labels of a shared reference taxon and expects the engine to return
`not_resolvable` with the reason *the declared reference source holds one taxon for both labels*.
For that to happen the panel must reach the engine. `results/a3_1/build_manifest.py` therefore
emits the sequences under **both** labels, which is what makes each label carry its true
reference depth and makes the two labels carry identical haplotypes.

**`reference_store()`** requires `(genome, copy_id)` to be unique and declares
`unit = "16S copy"`. Under D65 the same physical copy legitimately appears twice — same
accession, same locus tag, two labels. So `validate_reference_store()` refuses the panel, and it
refuses it **before `resolve()` runs**.

**The result is that D65's intended behaviour cannot occur.** The six panels it exists for are
rejected at the store boundary, and a refusal at that boundary carries no reason code, no verdict
and no entry in the error accounting D60 governs. The decision and the contract point in opposite
directions.

### The measurement

Unit: one store row, i.e. one (panel label, 16S copy) pair. Frame: the complete A3.1 store,
n = 114,271. Source: `results/a3_1/reference_store.tsv.gz`.

| quantity | value |
| --- | ---: |
| duplicated `(genome, copy_id)` pairs | **90**, affecting 180 rows |
| duplicated `(species, genome, copy_id)` triples | **0** |
| labels with an internal `(genome, copy_id)` duplicate | **none** |

All 180 rows are the four shared-taxid labels: *Micrococcus aloeverae* and *M. luteus* (82 rows
each), *Adlercreutzia equolifaciens* and *…_1* (8 rows each).

The six affected panels are `adult_gut::Adlercreutzia_caecimuris`,
`adult_gut::Adlercreutzia_equolifaciens`, `adult_gut::Adlercreutzia_equolifaciens_1`,
`skin::Micrococcus_aloeverae`, `skin::Micrococcus_luteus` and `skin::Rothia_mucilaginosa`.

### There is also a unit mismatch underneath it

`reference_store()` declares `unit = "16S copy"`. The store's rows are **(panel label, 16S copy)
pairs** — which is what `manifest_summary.json` and the exclusion log already call them. One copy
of one genome appears as two rows when two labels share its taxon, so the declared unit does not
describe the object. This is the same class of defect as the `tier` and `checksum` collisions, in
units rather than column names, and the column-contract test does not cover units.

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | Uniqueness key becomes `(species, genome, copy_id)` and the declared unit becomes `"label-16S copy"` | Measured to be unique already, so it costs no data. D65 becomes reachable. Changes a declared unit, and every figure counted per store row needs its unit restated |
| b | Keep the store at one row per copy and attach labels separately | Preserves `unit = "16S copy"` honestly. Needs a second table and a join everywhere the store is used today |
| c | Emit a shared taxon's sequences under one label only | Restores the contract and **reverses D65**: the other label has no reference, `panels_validate()` refuses the panel, and the engine never answers — the outcome D65 was written to avoid |
| d | Leave it, and report the six panels as refused at the store boundary | Honest, and leaves D65 as text that no code path can reach |

Option (a) is the only one that makes D65 reachable without a new table, and the uniqueness it
needs is already a measured fact rather than a hope.

### Not worked around in the meantime

The cache for the five-habitat run is built **per label**, where `(genome, copy_id)` is unique,
so the declared contract is satisfied exactly. The six panels are recorded in
`results/a3_1/five_habitat_run.tsv` with `stage = "reference_store"` and a note naming this
conflict in its own words, rather than appearing as a generic `resolve()` failure.

**What the conflict is actually costing, measured 26 November 2026.** Depth was computed from
the store directly for all 6 panels, bypassing `resolve()` so the store's uniqueness constraint
does not interfere.

| panel | target depth | min neighbour depth | clears D61's gate (≥7 both) |
| --- | ---: | ---: | --- |
| adult_gut::Adlercreutzia_caecimuris | 0 | 3 | no |
| adult_gut::Adlercreutzia_equolifaciens | 3 | 0 | no |
| adult_gut::Adlercreutzia_equolifaciens_1 | 3 | 0 | no |
| skin::Micrococcus_aloeverae | 41 | 9 | **yes** |
| skin::Micrococcus_luteus | 41 | 9 | **yes** |
| skin::Rothia_mucilaginosa | 9 | 9 | **yes** |

adult_gut's three would fail the depth gate regardless — moot in any case, since D43 bars a
verdict there on tier-applicability grounds alone. **skin's three clear the gate comfortably,
and skin's tier is applicable.** For these three, the conflict is not standing in front of a
depth problem; it is the only reason no verdict exists. Resolving this question would produce
three additional real verdicts in the one habitat, among these six, where a verdict was
otherwise available.

**Status:** **RESOLVED as implementation, 26 November 2026 — option (a) applied.**

The project lead declined to re-adjudicate a fix they had not seen, and gave the test to apply
instead: does widening the key preserve what D65 *means* — both labels present in the store, the
conflict surfacing as a distinct refusal reason rather than a panel blocked before it is asked —
or does it change that meaning? If it preserves, a uniqueness key is implementation and not a
new numbered decision.

**The test, applied before writing any code.** `abstain()` already implements D65's intended
branch (`shared_reference_taxon` → verdict `not_resolvable`, `reason_class =
"reference_taxon_shared"`, with a real computed ceiling) — this was never missing. The only
thing option (a) changes is whether `resolve()` is ever allowed to *reach* that branch for these
six panels. Both labels stay in the store either way; the reason stays the one D65 specifies
either way; the only thing that changes is that the engine is now actually asked, with a real
depth and ceiling behind the answer instead of an `NA` placeholder. This preserves D65's meaning
rather than changing it, so it is implementation, applied directly.

**Implemented.** `reference_store()`'s uniqueness key is now `(species, genome, copy_id)`
(previously `(genome, copy_id)`), with the declared unit renamed from `"16S copy"` to
`"label-16S copy"` throughout `references.R` and its tests, matching the unit mismatch this
entry had already noted. A new test (`test-references.R`) exercises the exact D65 shape
directly — same genome and copy_id, two species labels — and confirms it is admitted while a
genuine same-label duplicate still correctly errors. The full test suite passes. The runner
scripts' preemptive "D65 CONFLICT" early-exit branch, which existed only to work around the old
key, has been removed from both `run_five_habitats.R` and `run_five_habitats_deposits.R`; these
six panels now flow through the same `resolve()`/`abstain()` path as every other panel.

**Not yet re-run:** the five-habitat pipeline under the corrected key, to confirm the predicted
three real skin verdicts actually materialize. Launched as part of the same pass that applies
Q31's new V4 rows; results pending.

---

## Q29 — All six zero-amplification panels fail on one reverse-primer base, and `max_mismatch = 0` is an unexamined default, not a decision

**Raised:** 25 November 2026, checking the project lead's instruction not to accept the six
zero-amplification panels from the five-habitat run as merely degenerate.
**Blocks:** whether V3–V4 (Herlemann 2011 / D54) can serve the five Propionibacteriaceae and
Actinomycetaceae panels it currently refuses. Does not block the rest of the run.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Choosing or changing a threshold,
tolerance, cutoff, or sample size" is on the never-decide list. `max_mismatch` is exactly that
threshold, and so is whether a terminal-3′ policy applies.

### The two things checked, in order

**1. Is the matching code wrong?** Traced through `ispcr_one()`, `binding_sites()` and
`iupac_matches()` directly, not reconstructed. The forward primer is matched against the
template as given; the reverse primer is reverse-complemented before matching, because that is
the sequence its site presents on the top strand — exactly as the code and its documentation
say. Reproduced that logic independently in a short script and got the same answer the engine
gets. **The matching code is not the defect.**

**2. Is this a real primer–template mismatch, measured rather than assumed?** Yes, and it is
extraordinarily uniform.

Unit: one 16S copy. Frame: the five target species of the six refused panels — *Cutibacterium
acnes*, *C. granulosum*, *C. namnetense*, *C. modestum* (skin, Propionibacteriaceae) and
*Arachnia propionica* (oral, Actinomycetaceae). n = 210 sequences. Source:
`results/a3_1/reference_store.tsv.gz`, checked with IUPAC-aware scoring (a primer code is scored
as a match to any concrete base in its degenerate set, not by literal character equality).

| quantity | value |
| --- | ---: |
| forward site (341F) present, exact match, 0 mismatches | 209 of 210 |
| reverse site (785R, as its reverse complement), minimum mismatches | **exactly 1, in all 210** |
| position of that one mismatch, relative to the reverse-complemented primer | the same position in every sequence |
| what the primer calls for there vs. what every genome has | primer: `A` — genome: `C`, universally |

**All 210 sequences across two different families carry exactly one mismatch, at exactly the
same position, with exactly the same substitution.** That degree of uniformity across unrelated
lineages is itself informative: it is not noise, and it is not consistent with a mixed bag of
unrelated causes. It reads as a real, conserved difference between this primer and these taxa at
one base.

**What is not claimed.** This pattern resembles the general, often-discussed limitation that some
"universal" bacterial 16S primers under-amplify Actinobacteria, but no specific citation for *this*
finding has been retrieved and verified, so none is given. The claim here is the measurement
above, not an attribution to a named study.

### Why the null result is not simply correct as reported

`max_mismatch = 0L` is `binding_sites()`'s and `ispcr_one()`'s bare function default. It was never
overridden in the five-habitat runner, and it is not set by any numbered decision — checked
directly: no mention of `mismatch` in `DECISIONS.md`, and the implementation plan
(`REGIONEER_IMPLEMENTATION_PLAN.md`, §2.3 rule 7) anticipates "an explicit terminal 3′ policy" as
something to be decided, not something with a fixed value yet. `three_prime` is likewise `NULL`
by default — unset, not zero.

So the six refusals are correct **given** zero tolerance for mismatch anywhere in either primer.
Whether zero tolerance is the right governing rule for this project is exactly the kind of
decision `CLAUDE.md` reserves, and reporting these six panels as "no usable product" without
saying that the result depends on an unexamined default would be the threshold-with-no-stated-
derivation failure the audit checklist watches for.

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | Declare `max_mismatch = 0` the governing value, with this measurement as its basis, and report the six panels as a found limitation of V3–V4 on these taxa | Honest and defensible, but forecloses ever amplifying them with this primer pair under this engine |
| b | Declare a non-zero `max_mismatch` (commonly 1–2 in in-silico PCR practice) as the governing value for the whole engine | Changes every ceiling and verdict computed anywhere in the project, not only these six panels, since it is a global engine parameter |
| c | Declare a terminal-3′ policy that tolerates an internal mismatch away from the extreme 3′ end but not at it, and test whether this mismatch's position (not at the very terminus) falls inside that tolerance | The method the implementation plan itself anticipated. Needs the policy's shape specified, which is a second threshold |
| d | Leave `max_mismatch = 0` as the default it is, and report the six panels as refused under an unexamined setting, flagged as such | Changes nothing now, but the honesty cost is carried in every report that touches these six panels until this is resolved |

**Status:** **RESOLVED by the project lead, 26 November 2026 — option (c), with its terminal
window declared explicitly: `n_terminal = 5` primary, `n_terminal = 3` sensitivity, both at
`three_prime_policy$max_mismatch = 0`, crossed with the global sweep `max_mismatch` = 0, 1, 2
that §8.2 itself names.**

**The position measurement that decided it, 26 November 2026.** Computed directly from
`reference_store.tsv.gz`, not reconstructed: all 210 sequences' single mismatch sits at position
19 of 21 in 785R's own 5'-to-3' sequence - two bases from its 3' terminus. That is inside any
terminal window between 3 and 5 bases, so the hoped-for alternative (a 5'-proximal mismatch,
meaning these organisms amplify in reality and the strict matcher is wrong) does not hold; this
reads as a real, position-specific binding failure.

**Why 5 primary / 3 sensitivity, and why both are run from the start rather than one now and the
other later.** The project lead: "the conventional terminal window in in-silico PCR is 3 to 5
bases... record it honestly as what it is: a conventional choice, not derived from this
project's data, with the sensitivity run reported beside it... If a future panel's mismatch
lands at position 4 or 5, the sensitivity pair is what covers you." Declared and used as a pair,
not a single value with an afterthought backup.

**Verified computationally, not asserted**, against all 210 affected sequences via `ispcr_one()`
directly (the real engine path, not a hand-rolled reconstruction) - and this verification found
a second, independent defect in the engine itself before it could confirm anything.

**A real bug, found by actually running this rather than trusting the policy by name.** The
first run of the six-combination sweep gave the opposite of the prediction: 209 of 210
sequences *amplified* at `max_mismatch ≥ 1`, with or without a terminal policy. Traced rather
than dismissed as a parameter choice: `ispcr_one()` passes the **reverse-complemented** reverse
primer into `binding_sites()`/`iupac_matches()` (Stage 2.3 rule 7), and `three_prime`'s window
was being read off `utils::tail()` of *that* string unconditionally - which is the real primer's
**5' end**, not its 3' end, because reverse-complementing swaps which end is which. Confirmed
with a minimal hand-built probe before touching any code: a mismatch planted at the reverse
primer's true 3' end was **not** caught by `three_prime_policy(5, 0, ...)`, and one planted at
its true 5' end **was** - exactly backwards from what the policy exists to encode. No run
anywhere in this project had ever supplied a non-`NULL` `three_prime` before this check, so
nothing already reported is affected; this was caught on its first real exercise, not after
shipping.

**Fixed.** `iupac_matches()` and `binding_sites()` gained an explicit
`oligo_reverse_complemented` parameter; `ispcr_one()` now passes `TRUE` on the reverse primer's
call and the default `FALSE` leaves the forward primer's path (never reverse-complemented)
exactly as it was. Two regression tests pin the corrected behaviour down directly, by position,
not just by outcome. Full test suite passes.

**Re-verified after the fix**, same 210 sequences, same six combinations: every one now returns
`no_product`. The verdict is robust to the undeclared parameter, which is the condition under
which a conventional, undisclosed-basis value is adequate (the same treatment D13's 25%
companion tolerance received). A control check confirms the sweep is doing real work on the
corrected code too: at `max_mismatch = 2` with **no** terminal policy, these same sequences
amplify - so the terminal policy, not the global mismatch count, is what correctly keeps the
verdict `no_usable_product`.

**This is reported as a finding, independently interesting, and explicitly not load-bearing for
any verdict in the paper** - a framing correction from the version above. Checked directly: the
six panels' neighbour- or target-side depth is independently below D61's gate regardless of
PCR outcome (e.g. skin's *Cutibacterium modestum* has depth 3 against a required minimum of
13), so their `insufficient_evidence` verdict is doubly anchored - it does not depend on
whether the primer-mismatch question resolves one way or the other. A widely-used primer pair
(Herlemann 2011 / 785R) failing on a specific genus (*Cutibacterium*, plus *Arachnia
propionica*) because of a 3'-proximal mismatch, recurring independently in two separately
extracted reference sources, is still exactly the assay-specific failure this tool exists to
surface and belongs in the results write-up - but as a real observation about primer coverage
against specific taxa, not as the reason those six panels are refused. That framing is stronger
than the original, since it cannot be attacked as the parameter choice doing the work.

**The general sweep was run, in full, after the project lead's own critique of the first
attempt to skip it.** A six-combination check confined to the six known panels' 210 sequences
was not sufficient to license the general claim: an "upper-bound" shortcut (check only
`max_mismatch={1,2}` with no terminal window, reasoning that a window only restricts further)
was proposed and then shown to be invalid - the ambiguity ceiling is **not monotone** in the
amplification set (adding a target-unique sequence raises it; adding one shared with a
neighbour lowers it), so agreement at the two un-windowed endpoints does not prove agreement
at a windowed setting in between. Checked, not merely accepted as a caveat: of 38,367 rows
already amplified at `mismatch=0` in the deposits tier, exactly 1 flips to `multiple_products`
at `mismatch=2`, confirming the non-monotonicity is real in this data, not only in principle.

**The correct, non-inferred route:** `mismatch_positions()` was added to the engine (closing a
real, pre-existing gap against protocol §8.2, which requires primer mismatches recorded by
position - independent of needing it for this check), and one position-tagged scan per tier was
run at `max_mismatch=2` (the superset of every other grid cell). Every other cell - mismatch 0,
1, and both terminal windows (5 and 3) at each mismatch level - was derived as a validated
**filter** over that one scan's recorded positions, not rescanned and not inferred: the filter
logic was proven to reproduce the real, independently-scanned mismatch-0 and mismatch-1
deposits results row for row (0 of 41,130 rows differed) before being trusted for the windowed
cells, which have no independent scan to check against. Three rows (`multiple_products` at
mismatch=2, all in deposits) could not be filtered and were resolved directly; all three are a
clean single product at mismatch 0/1 under every window and `multiple_products` at mismatch=2
under every window, so they add no complexity to the windowed comparison.

**Result, both tiers, full grid, every cell run through the real `resolve()`/`abstain()`
pipeline independently: zero verdict changes.** Mismatch {1, 2} crossed with terminal window
{5, 3, none}, complete_genomes and deposits_16s, 795 panel-assay rows per cell - no cell differs
from the `mismatch=0` baseline, anywhere. This closes the grid as **proven**, not inferred from
endpoint agreement, which is the distinction the project lead's critique turned on.

**The scattered 600-700 rows are their own small, honest finding, costing nothing to state.**
Raising `max_mismatch` rescues roughly 600-700 of ~41,000-67,000 rows per mismatch level per
tier, scattered across 34-45 distinct species per assay - not confined to *Cutibacterium*/
*Arachnia*. Checked: these are ordinary, scattered single-base strain-level variants, not a
second systematic primer defect (no shared position, no shared substitution, unlike the six
panels' uniform case). None of them move any panel's verdict. Single-base primer-template
mismatch at strain level is, on this evidence, ordinary rather than exceptional, and the engine
is robust to it.

**Three further defects found and fixed in the course of this verification, all now covered by
tests:** (1) `resolve()` accepted a hand-built observations cache that skipped the
`observation()` constructor, failing only deep inside `collisions_build()` on whichever panel
happened to have real product - the third instance of this exact shape of defect (class
stripped on combination, the earlier two being `assays_extract()`'s `rbindlist()` and the
five-habitat runner's per-label cache). `resolve()` now refuses a bad cache entry at the door,
naming which assay's entry is wrong. (2) `ispcr()` itself silently dropped the two new mismatch-
position columns on their way out, reconstructing its row from a hardcoded column list - caught
before a scan was wasted on it, not after. (3) a three-hour scan with no resume point is itself
a standing risk independent of any one bug: `ispcr_scan.R` now writes one chunk per label,
atomically, and skips completed labels on restart - smoke-tested end-to-end (launched, killed
mid-run, relaunched, confirmed exact resume) before being trusted on the real runs, which
completed cleanly, launched detached from this session via `caffeinate -i nohup ... & disown`
(confirmed reparented to PID 1) after three prior attempts were killed mid-run by what looks
like a session- or sleep-related interrupt rather than anything in the code.

**Status: fully resolved, proven rather than caveated.** Scripts: `results/a3_1/ispcr_scan.R`
(resumable, position-tagged scanner), `results/a3_1/q29_sweep_grid.R` (the validated-filter
grid, run through the real pipeline). Data: `results/a3_1/ispcr_scan_{dep,cg}_mm2_pos.tsv`.

---

## Q30 — The two tiers disagree on 36% of overlapping panels, and the deeper tier is decisive in every single case: a common-scale rule for reporting across tiers

**Raised:** 26 November 2026, comparing the completed `complete_genomes` and `deposits_16s`
five-habitat runs panel by panel.
**Blocks:** nothing today — both runs stand as independent, separately reported results. It
blocks any claim that a target has *one* verdict once both tiers have been run on it, and it
blocks Stage 6/7 if a panel could be curated or evaluated under either tier without a stated
rule for which one speaks.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Choosing which sampling frame a
result is computed on" is on the never-decide list. Picking complete-genomes or deposits as
authoritative for a disagreeing panel is exactly that choice.

### The measurement

Unit: one panel. Frame: the 42 D53 panels that reached an actual verdict (`abstain` stage, not
`resolve_only` or a refusal) under **both** `complete_genomes` and `deposits_16s`. Source:
`results/a3_1/five_habitat_run.tsv` and `five_habitat_run_deposits.tsv`, both already
integrity-checked.

| | n |
| --- | ---: |
| panels with a verdict under both tiers | 42 |
| agree | 27 |
| **disagree** | **15 (36%)** |

**In every one of the 15 disagreements, the tier with the greater `min_depth` for that specific
panel gives the decisive verdict, and the shallower tier either gives no decisive answer at all
or gives a different one:**

| disagreement type | n | example |
| --- | ---: | --- |
| deeper tier decisive, shallower tier `insufficient_evidence` | 9 | skin *Streptococcus mitis*: deposits depth 38 → `not_resolvable`; genomes depth 2 → `insufficient_evidence` |
| **deeper tier decisive, shallower tier decisively *disagrees*** | **3** | skin *Staphylococcus epidermidis*: deposits depth 463 → `not_resolvable`; genomes depth 28 → `resolvable` |
| deeper tier is `complete_genomes`, not `deposits_16s` | 4 | all four vaginal *Lactobacillus* panels: genomes depth 9 → `resolvable`; deposits depth 3 → `insufficient_evidence`, driven by *L. iners* specifically |

The three *Staphylococcus* cases (also *S. capitis*, *S. hominis*) are the serious kind:
**both tiers reach a decisive answer and the answers are opposite.** This is not a case of one
tier being too thin to speak — both speak, and disagree, at depths of 28 and 463.

### *L. iners* checked across both tiers, because the asymmetry is specific rather than general

| species | complete-genome depth | deposit depth |
| --- | ---: | ---: |
| *Lactobacillus crispatus* | 47 | 396 |
| *L. gasseri* | 28 | 479 |
| *L. jensenii* | 9 | 36 |
| **L. iners** | **30** | **3** |

*L. iners* is not thin in general — 30 complete genomes, comparable to its congeners. It is
specifically and sharply under-represented in standalone nuccore 16S deposits, a 10-fold gap in
the opposite direction from *L. jensenii* (36 deposits against 9 genomes). The two reference
sources disagree about which Lactobacillus species is the hard one to find data for, which is
itself informative and is not explained by either species simply being obscure.

### The candidate rule, and why it is not applied

The pattern suggests: **for any panel run under both tiers, report the verdict from whichever
tier has the greater `min_depth`, with the other tier's verdict and depth reported alongside it
rather than discarded.** This is close to D62's existing precedent (both candidate keying
statistics reported for every habitat, standing sensitivity) applied one level out, to tier
choice instead of statistic choice — and the project lead's own Q19 principle, "neither source is
conservative, so union/don't choose," cuts the other way here precisely because this is choosing
*which verdict*, not unioning two congener sets that can only grow.

**What is not yet known, and what a frozen rule would need before it is safe:** whether
"deeper tier wins" is a *general* fact about these two reference sources, or an artefact of
which 42 panels happened to have enough depth on both sides to compare. 42 panels is not a large
basis for a rule meant to apply across every future panel-tier pairing, and the three
decisive-vs-decisive cases are all one genus (*Staphylococcus*) in one habitat (skin).

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | Freeze "deeper tier's verdict is reported as the result; the other tier's verdict and depth travel with it" | Matches the measured pattern exactly (15/15). Commits the project to a rule derived from 42 panels, mostly one genus for the hard cases |
| b | Report both tiers' verdicts always, with neither privileged, mirroring D62's standing-sensitivity form exactly | Costs nothing beyond what is already computed. Leaves "which one is right" unresolved for the three *Staphylococcus* panels where it matters most |
| c | Treat the two tiers as a single combined depth per D43's original Stage 1 definition (sum rather than max) | Reopens a choice D43 did not actually need to make for coverage percentages (a feasibility proxy), now for VERDICTS, where summing a genuinely resolving tier with a genuinely refusing one is a different claim than summing two counts |
| d | Decline to combine; report each tier's run as its own separate, complete result, as both are currently reported | What stands today. Leaves a target's "actual" status undefined whenever both tiers have been run and disagree |

**Status:** **RESOLVED by the project lead, 26 November 2026 — deposits_16s declared primary;
complete_genomes reported beside it as a sensitivity, never averaged or chosen between per
panel.** Resolved on the structural fact that deposits_16s is the only tier applicable in all
five habitats under D61, while complete_genomes is barred in adult_gut and oral under D43 — not
on a preference among the verdicts either tier happens to give.

The common-scale combining rule (deposits + 2.00 × genome-derived, deduplicated by sequence) is
explicitly **deferred to Tier 2**, not applied here: summing assumes the two sources sample the
same diversity, unchecked.

Both five-habitat runs were then re-run under this turn's other fixes (Q28, Q31, and the Q29
engine correction) with all three assays now in `assays.tsv`, and the full primary/sensitivity
comparison is written up in `results/a3_1/tier_comparison.md`: 96 of 135 comparable (panel,
assay) rows agree across tiers, 39 disagree. The vaginal flip reported here originally
(V3-V4 only) reproduces identically across all three assays, confirming it is a property of the
two reference sources and the habitat, not of the primer pair used to query them - the "fifth
non-transport result." A second, assay-dependent pattern was found in the same pass: three skin
*Staphylococcus* panels disagree across tiers under V3-V4 only (a narrow, near-tolerance
disagreement) but agree decisively under either V4 assay (both tiers call `not_resolvable`
outright, at much lower ceilings) - assay choice changing which disagreement exists, not only
its margin.

## Q31 — V4's forward oligo is now verified; which reverse oligo makes it "the V4 assay" is a pairing choice, not a fact

**Raised:** 26 November 2026, immediately after verifying 515F from a primary record.
**Blocks:** writing a `V4` row to `assays.tsv`. Does not block anything already written: V3–V4 is
unaffected, and `806RB_Apprill2015` and the two new Caporaso oligos below are written as
unpaired, verified facts, not as a decision about which assay they form.
**Why it is a decision, not implementation:** `CLAUDE.md` — "Adding, removing, or substituting a
method, model, baseline, or dependency" is on the never-decide list. No single paper states
"515F paired with 806RB"; pairing a forward oligo from one paper with a reverse oligo from a
different, later paper is choosing which published primer set stands for "V4" in this project,
and the project's own prior note on this exact point ("much of the field now runs the modified
ones... writing an unverified sequence now would put exactly that ambiguity into the frozen
reference layer") already flagged variant choice as consequential, before this was a live choice
rather than a hypothetical one.

### What changed

515F is now verified from a primary record: **Caporaso et al. 2012, *ISME J* 6:1621–1624, doi
10.1038/ismej.2012.8, PMC3400413**, Supplementary File 1 (`ismej20128x2.txt`), retrieved via a
real browser session past PMC's proof-of-work gate. That same file also gives the original,
unmodified 806R, with no citation attached to either sequence. Both are written to
`oligos.tsv` as `515F_Caporaso2012` (forward, `GTGCCAGCMGCCGCGGTAA`, degeneracy 2) and
`806R_Caporaso2012` (reverse, `GGACTACHVGGGTWTCTAAT`, degeneracy 18). Neither is paired into an
assay row.

The table already holds a third reverse oligo, `806RB_Apprill2015` (verified earlier this week),
Apprill's single-position H→N revision of `806R_Caporaso2012`, written specifically as unpaired
because at the time no V4 forward oligo existed to pair it with. That reason no longer holds —
515F now exists — which is what turns this from "wait for retrieval" into "choose a pairing."

### Options

| | Option | Consequence |
| --- | --- | --- |
| a | `515F_Caporaso2012` + `806R_Caporaso2012` — the pair that actually co-occurs in one originating record, mirroring how the V3–V4 row was written | Matches the project's own precedent for what counts as "a pair" (same paper, same table). Evaluates the original, more degenerate reverse primer, which the field has largely moved away from since 2015 |
| b | `515F_Caporaso2012` + `806RB_Apprill2015` — the combination most current EMP-protocol work actually runs | Matches current field practice, not a single paper's own stated pair. Apprill 2015 revised 806R in isolation and never states it paired with Caporaso's 515F as "the" V4 primer set, so this pairing is still assembled by this project, not read off a page |
| c | Write both rows (a) and (b), privileging neither | Costs nothing beyond what is already verified. Leaves "which one is the V4 result" unresolved wherever downstream code expects one row per named assay |
| d | Decline to write any `V4` row yet; hold until 515F-Y (Parada 2016) is either verified or confirmed closed, so the choice is made with the full variant set in view rather than two out of three | Keeps the five-habitat run on V3–V4 alone, as it already is. Defers the pairing question rather than resolving it |

**Status:** **RESOLVED by the project lead, 26 November 2026 — option (c) applied: write two
`V4` rows, neither canonical.** "Two forwards for one span are two ordinary rows (D68); two
pairings of the same oligos are the same case one level up."

**Implemented.** `assay_table_columns()` gained a `pairing_provenance` field
(`"documented-by-source"` vs. `"declared-by-this-project"`); `assays.tsv` now carries
`V4_515F-806R_Caporaso2012` (documented-by-source - both oligos sit in the one paper's
Supplementary File 1) and `V4_515F-806RB_Caporaso2012-Apprill2015` (declared-by-this-project -
no retrieved record states this pairing). `read_length = 151` on both is Caporaso 2012's own
MiSeq figure, not invented.

**Both five-habitat runs completed on all three assays** (V3-V4 plus the two V4 rows), 795
panel-assay rows each tier, zero errors, row-shape verified. One measured consequence worth
flagging for whoever next reads these two rows side by side: **806R and 806RB are
indistinguishable in this dataset** - identical verdict counts in every habitat, both tiers -
because the single base this project's panels never carry the degenerate difference (G) that
806RB's N was widened to tolerate over 806R's H. This is a property of the D53 panels'
sequences, not evidence that the revision doesn't matter generally. See
`results/a3_1/tier_comparison.md` for the full comparison, including where V3-V4 and V4 *do*
differ substantially (the skin *Staphylococcus* panels, under Q30 above).
