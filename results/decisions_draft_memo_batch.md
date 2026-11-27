# Drafted decision text — the memo batch, 24 November 2026

`DECISIONS.md` is not agent-editable. This is text for you to accept, change or reject. Nothing
here has been written into `DECISIONS.md`.

**Numbering.** `DECISIONS.md` ends at D52. `results/a3_2/decisions_draft_q18_q20.md` proposes
D53, D54 and D55 for Q18, Q19 and Q20, which were resolved and measured earlier today. This file
continues at D56. If you renumber that file, shift these by the same amount.

**What this file covers.** The two decisions the memo asks for — adult gut final for v1, the
estimator to Tier 2 — and the three remaining questions from the memo's list of six: Q15, Q16,
Q17. Q18, Q19 and Q20 are in the other file, measured.

**One number I cannot supply.** D58 below needs a figure for the secondary tolerance. The memo
describes its properties but states no number. `OPEN_QUESTIONS.md` Q15 records **25%** as your
own stated figure, described there as defensible, so that is what the draft carries — as a
quotation of your figure, not a choice of mine. If 25% is not the number you want, change it;
`CLAUDE.md` puts "choosing or changing a threshold, tolerance, cutoff, or sample size" on the
never-decide list.

---

## D56 — Adult gut's verdict is indeterminate, and that is final for v1

D51 recorded adult gut's verdict as indeterminate and left it "not assigned by this decision".
This decision assigns it: **indeterminate is the v1 answer, not a gap in the v1 answer.**

*Basis.* The 30% crossing for adult gut sits at a target depth of **T = 24**. The measured
per-block range of required depth is **5 to 125 with a median of 15** (D49, D50,
`results/target_threshold_checks.md`). The crossing therefore lies inside the range of values
the parameter actually takes, close to its median. A verdict that moves depending on where in a
25-fold measured spread the threshold is placed is not a verdict awaiting more work. It is a
measurement of a quantity that does not transport, which is D50's finding landing on a case.

*What is reported.* Four habitats resolve, one refuses, one sits at the boundary where the
answer depends on taxon-specific depth requirements. Adult gut's coverage is reported with its
crossing of 24 and the measured range of 5 to 125 beside it, per D51, wherever it appears.

*What this closes.* Adult gut no longer requires the unseen-mass estimator, a scoped Stage 3
extraction, or a calibrated bound form before v1 can state its result. Those were on the
critical path for a gap that is not a gap.

*What it does not close.* It does not make a wrong "resolvable" verdict acceptable anywhere, and
it does not retire the estimator as a finding. See D57.

---

## D57 — The unseen-mass estimator descends to Tier 2 of the de-scoping ladder

D52 authorised the estimator for development and named the outstanding work: it is too
conservative below depth 50, giving up 66 points of coverage at depth 20 to save 5.3 points of
error, because Good-Turing is unstable when few haplotypes have been seen. **That work moves to
Tier 2 of the D9 ladder, under D31's dating rule.** The gate-test result in D52 stands as a
measured finding and is reported; it is the *development* that descends, not the result.

*What ships instead.* The fixed two-field refusal table of D49, with the values confirmed by
D59.

*Three consequences, recorded here so they are not discovered later.*

1. **D52's dissolution of D50 lapses.** D52 says the estimator dissolves D50's transport
   problem, because a per-panel estimate makes the 25-fold spread the thing the rule reads
   rather than the thing it must survive. With the estimator at Tier 2, the shipped rule does
   not read it. **D50 is reported as a standing, unaddressed limitation of v1**, and the paper
   says so.

2. **Q16 changes from moot to binding.** Q16's current status reads "nothing applies them,
   because `abstain()` stops on Q15 first". Once the fixed table is what ships, 13 and 7 are the
   numbers the tool uses on every verdict. They need D59 rather than deferral.

3. **The A-versus-A2 bound-form choice descends with the estimator.** Both forms are margins on
   the estimator. Neither is adopted; neither needs to be. Q15's remaining content is the
   tolerance itself, not the form — see D58.

*A descent trigger is required.* Under the drafted D61
(`results/decisions_draft_d31_replacement.md`), which replaces D31's projected dates with events
stamped when they occur, this item descends at **Stage 5 exit**, alongside the mock-community
hunt. The date is recorded in `STAGE_LOG.md` on the day Stage 5 exits and reads `not yet
triggered` until then. If you keep D31's projected dates instead, this item needs a date of its
own and I have not set one, because scheduling is yours.

---

## D58 — A secondary error tolerance, subordinate to D13 (resolves Q15)

D13 declares a maximum rate of wrong **"resolvable"** verdicts of 10% and is silent on the other
branch. The silence was deliberate and the asymmetry is real: a wrong "resolvable" verdict
propagates into published identifications, while a wrong "not resolvable" verdict costs the user
an assay they could have run. Not governed is not the same as does not matter.

> **The rate of wrong "not resolvable" verdicts is reported against a secondary tolerance of
> 25%. It is explicitly subordinate to D13 and is reported rather than guaranteed.**

*Why looser.* The two branches have different costs, stated above. The figure is not a weaker
standard applied carelessly; it is a different standard applied to a different failure.

*Why reported rather than guaranteed.* D13 is a guarantee on the branch that reaches published
identifications. A guarantee on the second branch would licence the rule to trade primary error
for secondary coverage, which is the trade D13 exists to forbid.

*What it governs in v1, stated precisely because I got this wrong in the first draft.* It
governs **error among refusals** — the share of the rule's "not resolvable" verdicts that are
wrong, denominator the calls made on that branch. The first draft of this decision said it
governs the fixed rule's **over-refusal** and cited brucella's 99.0%. **Those are two different
quantities with two different denominators, and 25% does not govern the second.**

- **Error among refusals**, which this tolerance governs: wrong "not resolvable" verdicts divided
  by all "not resolvable" verdicts. `err_no = wn / nn_` in `results/unseen_mass_calibrated.py`.
- **Over-refusal**, which it does not: draws where the observed data would have given the right
  verdict and the rule declined to give it, divided by all draws in the stratum. The brucella
  99.0% is this. At depths 2 to 12 the fixed rule **abstains**, issuing no verdict at all, so
  those draws are not "not resolvable" calls and do not enter the denominator above. A 25%
  tolerance on error among refusals is silent about them, and over-refusal at 99.0% would breach
  any tolerance stated on it.

Over-refusal therefore remains ungoverned after this decision. That may be the right outcome —
it is a coverage cost, not a correctness failure — but it should be a choice rather than an
artefact of which quantity the tolerance landed on.

*Measured position of the shipped rule.* Unit of analysis: the (block, span, depth, replicate)
draw. Frame: 140 cells, 20 blocks × 7 spans, target-only subsampling at 20 depths from 2 to 125,
100 replicates, 240,400 draws, margins fitted leave-one-block-out so every figure is out of
sample. Source: `results/unseen_mass_calibrated.py`, re-run read-only 25 November 2026; pooled
figures reproduced exactly.

| rule | answers | error on "resolvable" | error among refusals |
| --- | ---: | ---: | ---: |
| naive | 100.0% | 10.36% | 4.34% |
| **fixed T = 13 — what ships under D57** | **47.6%** | **5.50%** | **6.29%** |

Pooled, the shipped rule clears 25% on this branch with 18.7 points to spare. **Per depth it does
not look the same, and the tolerance is reported rather than guaranteed, so the report must carry
both:** error among refusals rises from 3.60% at depth 13 to **17.17% at depth 50** (n = 2,819
calls) before falling to 0.00% at depths 80 and above. The worst depth clears 25% by 7.8 points.
The concentration is in *sphingomonas* and *stenotrophomonas*, whose truth is resolvable but
whose thinned target overstates the deficit.

**What this decision may not claim.** That the shipped rule clears D13. Whether it does depends on
whether D13's 10% is pooled or per depth, which D13 does not say — raised as **Q24**. Pooled it
clears at 5.50%; at depth 13, the threshold the rule itself uses, it sits at **9.80%** against the
10% limit on an effective sample of order 140 independent cells, which is a null result. D58
should state its own figure and leave D13's to Q24.

---

## D59 — The refusal rule's two depth values are confirmed at 13 and 7 (resolves Q16)

D49 set both fields of the deposits tier to 13. The genome tier carries 7. Both were transcribed
from earlier work rather than written into a numbered decision.

> **Deposits tier: target depth 13, minimum neighbour depth 13. Genome tier: target depth 7,
> minimum neighbour depth 7. Both tiers' values are provisional in the sense D49 names — the
> data says both fixed values are the wrong form, not that these values are wrong — and both
> carry the same citation and the same provisional status.**

*Why this is now a decision rather than a deferral.* Under D57 the fixed table is what the tool
applies, so these ten rows stop being placeholders behind an unadopted estimator.

*Why 7 gets the same treatment as 13.* It is the same kind of number reached the same way. D43
uses ≥7 complete genomes as the genome-tier boundary; nothing in the evidence distinguishes the
standing of 7 from the standing of 13, and leaving one authorised and the other carried over
would be an accident of which was written down first.

*What provisional means here, verbatim from D49, because it is the finding and not a hedge:*
the data does not say 13 is wrong and 72 right, it says both fixed values are the wrong form.
The frozen table records that, and D57 records why the better form is not in v1.

---

## D60 — The freeze digest is md5 (resolves Q17)

> **The frozen rule table's digest is md5. No cryptographic-hash dependency is added.**

*Rationale, recorded now against the objection that will be raised later.* The digest's purpose
is to detect accidental change to a frozen table between Stage 5 and Stage 7 — a file edited,
regenerated, or reordered. It is not a defence against an adversary constructing a collision,
and there is no threat model in this project under which one exists. md5 is in base R via
`tools::md5sum`; sha256 needs `digest` or `openssl` in Imports, against an implementation plan
that fixes the package's dependencies at Biostrings, data.table, jsonlite, cli, yaml and
testthat.

*What the decision binds.* The digest is recorded when the table is frozen. Per D29 that is the
**end of Stage 6**, not Stage 5.2 — Stage 5 still writes `FROZEN_RULES.md` with the keying
statistic marked provisional and the freeze date set at Stage 6's exit. Nothing is recorded
before then.

---

## Not in this batch, and still open

**Q14 — the oral verdict's conditionality.** The memo's list of six does not include it, and it
is open. Oral is the headline habitat and its verdict rests entirely on `min_depth`, which D29
records as provisional and freezes at the end of Stage 6. The question is where that
conditionality is stated; at present it is stated nowhere the verdict appears. Option (c) in
`OPEN_QUESTIONS.md` — report both statistics for every habitat as a standing sensitivity — costs
nothing, since both numbers are already computed.

---

# Added 25 November 2026 — the rest of the batch

The 25 November plan names eight items. Five were already drafted above or in the Q18–Q20 file.
These are the remaining three, plus one contradiction to settle before the batch is written.

---

## The "18 February date" contradicts D61, and I have not chosen between them

The plan says to write "D56–D57 with the 18 February date". Yesterday's instruction was to stop
using projected calendar dates and record descent dates as and when the work is done, which I
drafted as **D61** (`results/decisions_draft_d31_replacement.md`). D61 deletes 18 February 2027
along with the rest of D31's projection.

Both cannot stand. Either:

- **D61 as drafted** — D57 descends at Stage 5 exit, date stamped when it happens; 18 February
  disappears; or
- **D31 kept, D61 dropped** — D57 carries 18 February 2027 and the ladder keeps its projection,
  in which case the measured case against that projection in D61 §1 still applies and should be
  answered rather than left in the file; or
- **both** — event triggers with 18 February 2027 as the backstop in D61's empty column, which is
  the one reading under which the plan's sentence and yesterday's instruction are both true.

The third is the only consistent reading, and it is also the repair D61 asks for. I have not
written it in, because a date is a scheduling decision.

---

## D62 — The keying statistic's conditionality is reported wherever a verdict appears (resolves Q14)

D29 selects `min_depth` as the abstention rule's keying statistic, marks the selection
**provisional**, and freezes it at the end of Stage 6. Oral's verdict rests entirely on it. That
conditionality is currently stated nowhere a verdict appears.

> **Both candidate statistics are reported for every habitat, as a standing sensitivity, wherever
> a K2 verdict or a coverage figure appears. Neither is presented alone.**

This is `OPEN_QUESTIONS.md` Q14 option (c). It costs nothing: both numbers are already computed.
Option (a) — stating the conditionality only on oral, where it bites — follows a pattern the
project has adopted twice before, and is the alternative if the standing form is too heavy.

*Why it matters more than its cost.* Oral is the headline habitat, the one that refuses, and the
refusal is the finding the paper leads with. A verdict that rests on a statistic chosen on eight
heterogeneous panels, with a panel random-effect SD of 1.82 to 3.59 in log-odds, and not frozen
until Stage 6 exits, is conditional. Reporting it as conditional is the same discipline the paper
is selling.

---

## D63 — The analysis unit when the *reference* source is the coarser one (relates to Q22)

**This is not an application of D45 and should not be written as one.** D45 says the analysis
unit is the coarsest unit **the prevalence source** can resolve. In D45's case the prevalence
source was the coarser one — the profiler could not call *L. mulieris*. In Q22 it is the finer
one: MetaPhlAn splits `Adlercreutzia equolifaciens` into two SGBs and distinguishes *Micrococcus
aloeverae* from *M. luteus*, while NCBI holds one taxid for each pair. Read literally, D45 keeps
both pairs separate, because the prevalence source resolves them.

So a rule taking the coarsest unit **across all declared sources** is a new rule with the
opposite direction of effect, and it needs its own entry:

> **Where the declared reference source cannot distinguish two labels the prevalence source
> distinguishes, the two labels are one analysis unit. Prevalence and reference depth are both
> computed on the lumped unit, as in D45.**

*Measured effect.* Two pairs, both inside a single habitat. Source:
`results/taxonomy_crosswalk.tsv` and `results/a3_1/assembly_census.md`.

| labels | taxid | habitat |
| --- | ---: | --- |
| `Adlercreutzia equolifaciens`, `Adlercreutzia equolifaciens_1` | 446660 | adult_gut |
| `Micrococcus aloeverae`, `Micrococcus luteus` | 1270 | skin |

Panel counts fall by 2 — adult gut 76 → 75, skin 28 → 27 — because in each case the pair were
each other's congener and the lumped unit has no congener left from that pair.

*One thing this rule does not define and D45 did.* D45's lumped prevalence was the coarser
source's own number, already measured on the lumped unit. Here the coarser source has no
prevalence at all, so lumping requires combining two prevalence figures from the finer source,
and prevalence is a share of samples rather than a count — it does not add. **How the lumped
prevalence is computed is undefined and is not a detail.** Both pairs sit near the 0.25 cut's
neighbourhood, so the method could move panel membership.

*The alternative, for the record.* Q22 option (b) keeps both labels and lets the engine return
"not resolvable". That reports the limit instead of removing it, at the cost of two guaranteed
refusals that are not about reference depth — which is exactly the confusion D58 is trying to
keep out of the error accounting.

---

## D64 — Zero versus missing is a fourth standing check (new)

D11 declares three standing checks: unit, leakage, frame. D47 adds taxonomy version. This adds a
fifth entry to that set, from a defect rather than from a principle.

> **Every count distinguishes a measured zero from a failed query. A request that did not
> succeed is never recorded as a count of zero, and a count of zero states that the query
> succeeded and returned nothing.**

*The case that forced it.* On 24 November 2026 `results/a3_1/census_assemblies.py` recorded
`complete_or_chromosome = 0` for **all 483 panel species**. The level filter was sent as a
comma-joined list, which the NCBI endpoint rejects with HTTP 400; the rejection arrived in a
field named `error` while the code tested only `errors`; and `int(d.get("total_count") or 0)`
turned the unanswered request into a measurement of none. Had it stood, the
complete-or-chromosome tier would have read as empty in every habitat. The repair moved 174
species at zero to 165, and 108 clearing D43's tier of 7 to 114.

*Why it belongs with the other three rather than in a code comment.* It is the same class of
error as a unit mismatch: the number is well formed, nothing crashes, and the defect is invisible
in the output. The three existing checks were each adopted after one instance; this is one
instance.

*Implemented where it has been found so far.* `census_assemblies.py` now separates an error body
under either key, a genuine zero (the endpoint returns an empty object), and an unexplained
answer, which is recorded as an error rather than coerced. Nothing else has been swept for the
same pattern.

---

## Q21's cap — measured, and the question has moved

The plan asks which route A3.1 takes, and the measurement is in `OPEN_QUESTIONS.md` under
"Addendum to Q21 and Q23". On `GCF_000012825.1`: the annotated-feature file is **6,983 bytes**
against **1,533,562 bytes** for the whole assembly, a factor of 220. Over the census's 17,596
complete-genome assemblies that is of order 123 MB against 26 GB.

**Confirmed: on the feature route the cap is moot and *E. coli*'s 5,597 is parsing.** Two
findings move the question rather than closing it:

1. The §3.1 **boundary audit cannot run on feature files** — they hold the extracted feature with
   no flanking sequence, and all seven 16S copies in the measured assembly are exactly 1,528 nt,
   so the file cannot exhibit boundary variation. The audit needs whole assemblies for whatever
   subset it runs on, **and that subset size is the cap decision** — on a sample, not on 17,596.
2. Q23's `cmsearch` option is **less independent than that entry claimed**: every 16S record
   carries `db_xref=RFAM:RF00177`, the same Rfam model, so NCBI's annotation already used it.
   `barrnap` uses its own HMMs and remains independent.

So the drafted decision is in two parts, and neither number is mine:

> **A3.1's locked primary extraction reads RefSeq's annotated rRNA features, with no per-species
> cap. The boundary audit of §3.1 runs on a declared sample of whole assemblies of size N, drawn
> by a declared procedure.**

N and the drawing procedure are both sample-size decisions. The plan's own instruction — that a
cap "should be high and declared, since truncating the frequency spectrum costs exactly what the
unseen-mass work reads" — applies to the audit sample, and it applies with less force there,
because the audit measures boundary accuracy rather than the frequency spectrum. The spectrum is
read from the uncapped feature route.
