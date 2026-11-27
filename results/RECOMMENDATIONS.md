# Recommendations on every open question, 25 November 2026

One recommendation per open question, with the reason and what it costs if wrong. Written at the
project lead's request so the batch can be approved in one pass. **Nothing here is written into
`DECISIONS.md`**, and each remains the project lead's call — `CLAUDE.md` puts thresholds,
tolerances, units, frames, sample sizes and dependencies on the never-decide list.

Order is dependency order, not question-number order. Q24 comes first because Q16 and D58 both
rest on it.

---

## 1. Q24 — is D13's 10% pooled or per depth?

**Recommended: option (d), which resolves to per depth.** Declare the unit as **per depth**, and
record that D13's own derivation was already per depth.

*Why this is not a choice between two equal readings.* D13 reads: "From the five-depth error
curve (R² = 0.98) this corresponds to a reference depth of **12.4 independent organisms per
species**." A curve whose x-axis is depth and whose y-axis is error rate is a per-depth object by
construction. Reading 10% off it at depth 12.4 is a statement about the error rate *at* a depth.
**The pooled reading is the novel one, not the per-depth reading.** Nobody declared a pooled
rate; it appeared later as a convenient summary.

*What the measurement then says.* Error on the "resolvable" branch is monotone decreasing in
depth, and the shipped rule's worst answered depth is its threshold:

| depth | 13 | 15 | 20 | 25 | 30 | 40 | 50 | 65 | 80 | 100 | 125 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| error on "resolvable" | **9.80%** | 9.09% | 7.01% | 5.71% | 5.70% | 4.35% | 3.80% | 2.71% | 1.96% | 1.38% | 0.50% |

**A threshold derived as "the depth where error equals the tolerance" will always sit at the
tolerance at that depth. 9.80% at depth 13 is what a correctly derived threshold looks like, not
a defect.** D13's curve puts 10% at depth 12.4; at depth 13 it predicts just under 10%; the
calibrated run measures 9.80%. That is consistency, **not independent corroboration** — both
figures come from the same `gLM-screened` data by different computations, so it is a check that
the two agree, not a second source agreeing.

*What this costs.* The pooled 5.50% can no longer be quoted as the rule's error rate. That is a
loss of a flattering number and a gain in an honest one, and the pooled figure was partly earned
by abstention in any case: the fixed rule abstains on 100% of draws below depth 13, and at every
depth above it its figures are identical to the naive rule's.

*What to state alongside it.* At depth 13 the margin to the limit is 0.2 points on 140 cells ×
100 replicates, so the effective independent n is of order 140 and the interval spans 10%. The
right sentence is "at the tolerance at its threshold depth, below it at every greater depth",
not "clears D13".

Unit: the (block, span, depth, replicate) draw. Frame: 140 cells, 20 blocks × 7 spans, 20 depths,
100 replicates, 240,400 draws, leave-one-block-out. Source: `results/unseen_mass_calibrated.py`.

---

## 2. Q16 — the two depth values

**Recommended: option (b), confirm 13 and 7 in a numbered decision**, keeping D49's caveat that
a fixed value is the wrong form.

Q24 going per-depth is what makes this a confirmation rather than a transcription. 13 is the
depth at which measured per-depth error (9.80%) sits at the declared tolerance, which is what
D13 derived 12.4 to be.

7 is derivable end to end and should be written with its chain, which is what the project lead
asked for when they said 7 should get the same standing as 13:

> D13's 10% → depth **12.4** (five-depth error curve, R² = 0.98) → ÷ **2.00×**, the copy-set
> multiplier measured by A1.7 and recorded in D33 → **6.2** → ceiling under D41 → **7**.

Nothing in that chain is transcribed. Both tiers' values are declared, both carry D49's
wrong-form caveat, and all ten rows keep `status=provisional` until the Stage 6 freeze under D29.

---

## 3. Q15 — the secondary tolerance

**Recommended: declare 25%, per depth, reported rather than guaranteed**, and leave over-refusal
ungoverned but reported.

25% is the project lead's own figure. Per depth is recommended for consistency with Q24 — one
unit for both tolerances, or the two branches are measured in different units.

Error among refusals clears 25% at every depth: pooled 6.29%, worst depth **17.17% at depth 50**
(n = 2,819 calls), 0.00% at depths 80 and above. Worst-depth margin 7.8 points.

*Over-refusal stays ungoverned, deliberately.* It is a coverage cost, not a correctness failure,
and a tolerance on it would licence trading primary error for coverage — the trade D13 exists to
forbid. But it must be **reported**: on brucella at depths 2 to 12, 7 hard cells, the fixed rule
serves 0.0% and refuses unnecessarily 99.0% of cases it could have served correctly. That figure
belongs wherever the rule's coverage is reported.

---

## 4. Q14 — the keying statistic's conditionality

**Recommended: option (c), both statistics reported for every habitat as a standing sensitivity.**

It costs nothing — both numbers are already computed — and oral is the headline habitat, the one
that refuses, resting entirely on a statistic selected on 8 heterogeneous panels with a panel
random-effect SD of 1.82 to 3.59 in log-odds and not frozen until Stage 6 exits. Option (a),
stating it only where it bites, follows a pattern the project has used twice, and is the fallback
if the standing form is too heavy in the text.

---

## 5. Q21 — route and cap

**Recommended, two parts.**

**(i) Locked primary extraction reads RefSeq's annotated rRNA features, with no per-species cap.**
Measured: 6,983 bytes against 1,533,562 for the whole assembly on `GCF_000012825.1`, a factor of
220. Over 17,596 complete-genome assemblies that is ~123 MB against ~26 GB. *E. coli*'s 5,597
becomes parsing. No new dependency — A1.7 already uses this route.

**(ii) The boundary audit runs on one whole assembly per genus: N = 135.** This is a derived
number, not a round one. Of 483 panel species, 309 have at least one complete RefSeq genome, and
those 309 fall in **135 distinct genera** (174 genera over all 483; 64 families).

*Why genus rather than a flat number.* What the audit measures is whether NCBI's annotation calls
16S boundaries consistently. The thing that would make it inconsistent is taxonomic — annotation
pipelines behave differently across clades — so the sample should span clades, not species. One
per genus covers every clade that has a complete genome at all, and the sample size is then a
property of the panel set rather than a figure someone picked. Family-level stratification would
give N = 64 and is the cheaper alternative if 135 is too many.

*Why the cap is smaller than it looks.* The frequency spectrum, which is what the unseen-mass
work reads and what truncation would damage, comes from the **uncapped** feature route. The audit
sample only has to support a boundary comparison, so the project lead's "high and declared"
instruction applies with less force here.

---

## 6. Q23 — the second extraction method

**Recommended: option (a), `barrnap`.**

`cmsearch` with Rfam RF00177 should be rejected on a measured ground rather than on cost: every
16S record in the assembly I checked carries `db_xref=RFAM:RF00177`. **NCBI's own annotation
already used that model**, so running it again would audit this pipeline's application of the
model rather than provide an independent call. `barrnap` uses its own HMMs and is independent.
V-Xtractor targets variable regions rather than whole-SSU boundaries, which is not what §3.1 asks
to audit.

`barrnap` is an external binary, so the package's `Imports` are untouched — Biostrings,
data.table, jsonlite, cli, yaml, testthat stand. The dependency is on the analysis environment,
not the package.

---

## 7. Q22 — the two label pairs sharing one taxid

**Recommended: option (b), keep both labels, let the engine return `not_resolvable`, with a
distinct reason recorded.**

`abstain()`'s three verdicts stay as they are — `resolvable`, `not_resolvable`,
`insufficient_evidence` — so this is not a method change. What is added is a **reason** field
value: *the declared reference source holds one taxon for both labels*. Refusals carrying that
reason are counted separately from depth-based refusals, so they do not contaminate the error
accounting Q15 is trying to keep clean.

*Why not merge (option a).* Merging needs a lumped prevalence, and **prevalence is a share of
samples — it does not add**. How to combine two prevalence figures is undefined, both pairs sit in
the neighbourhood of the 0.25 cut, and an undefined step there could move panel membership.
Recommending (b) dissolves that problem instead of inheriting it.

*Why the reason matters more than the verdict.* `not_resolvable` on its own would read as a claim
that 16S cannot distinguish the two organisms. The true situation is that the declared reference
source holds them as one organism, which is a taxonomy disagreement, not a sequence fact. The
reason field is what keeps the output from asserting the stronger claim. It also preserves the
profiler's distinction in the record, which is itself one of the paper's findings: the two
declared versions of D44 disagree about how many organisms are present.

**This supersedes the D63 draft** in `results/decisions_draft_memo_batch.md`, which set out the
merge rule. D63 should be dropped rather than rewritten, and the reason-field version written in
its place.

---

## 8. Q17 — the freeze digest

**Recommended: option (a), keep md5, with the rationale recorded.** Unchanged from the standing
recommendation. The threat is accidental drift in a version-controlled file, not tampering; no
adversary exists in this project's threat model; and a permanent import in a deliberately light
package is a real cost for a property not needed. `tools::md5sum` is in base R.

---

## 9. The "18 February" contradiction

**Recommended: event triggers with 18 February 2027 as the backstop** — the third reading in
`results/decisions_draft_memo_batch.md`, and the only one under which the 25 November plan's
sentence and the 24 November instruction are both true.

So D57 reads: the unseen-mass estimator descends **at Stage 5 exit, or on 18 February 2027,
whichever comes first**. That fills D61's empty backstop column with a date that is already in
the plan, which is why this reading costs nothing to adopt.

Apply the same pattern to the other four Tier 2 items: the mock-community hunt at Stage 5 exit or
18 February 2027; the B6 Qscore comparison, the frozen reference encoder arm and the wider
simulation grid at Stage 6 half-curation or 18 February 2027.

---

## 10. D44's worked example

**Recommended: *Bacteroides vulgatus* → *Phocaeicola vulgatus*, taxid 821**, which carries
`Synonym: Bacteroides vulgatus Eggerth and Gagnon 1933 (Approved Lists 1980)`. It is the pair D46
exists to handle, so it illustrates the rule and its motivating case at once. Verified against the
retrieved record. The alternative, *Prevotella copri* → *Segatella copri* (taxid 165179), is also
correct and additionally shows the retrieval asymmetry.

---

## Summary

| # | question | recommendation |
| --- | --- | --- |
| 1 | Q24 — D13's unit | **(d) → per depth**; record that D13's curve was already per depth |
| 2 | Q16 — 13 and 7 | **(b) confirm both**, with 7's derivation chain and D49's caveat |
| 3 | Q15 — secondary tolerance | **25%, per depth, reported**; over-refusal ungoverned but reported |
| 4 | Q14 — keying statistic | **(c) both statistics, every habitat** |
| 5 | Q21 — route and cap | **features, no cap**; audit on **one assembly per genus, N = 135** |
| 6 | Q23 — second method | **(a) barrnap**; reject cmsearch as non-independent |
| 7 | Q22 — shared taxids | **(b) keep both, `not_resolvable` with a distinct reason**; drop D63 |
| 8 | Q17 — digest | **(a) keep md5** |
| 9 | 18 Feb vs D61 | **event trigger OR 18 Feb 2027, whichever first** |
| 10 | D44's example | ***Phocaeicola vulgatus*, taxid 821** |

Two of these change something already drafted: Q22's recommendation **supersedes D63**, and
Q24's recommendation changes what D58 may claim. Both are noted in the draft files.
