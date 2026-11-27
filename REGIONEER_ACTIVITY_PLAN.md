# Regioneer — activity plan and agent runbook

**Companion to:** `REGIONEER_IMPLEMENTATION_PLAN.md` v1.0
**Purpose:** how each stage is actually executed with a coding agent, what to give it, what to
check when it comes back, and what it is not permitted to decide.

---

## Part I — The control structure

The failure mode this is built against is not bad code. It is **an agent making a decision that
was not its to make, and the decision then propagating silently.** This project has already
seen four instances: a design-effect calculation whose two parameters were never declared; a
category error that treated a measurement as if it were an inference; a hypothesis closed
"decisively" on an interval the same document called inconclusive; and a threshold ("about five
genomes per species") that appeared without a stated basis.

All four have the same signature: **a number or conclusion with no traceable origin.** The
control structure below exists to make that signature impossible to produce quietly.

### I.1 Control files — create these before any code

In the Regioneer repository root:

| File | Who writes it | Rule |
| --- | --- | --- |
| `CLAUDE.md` | You, once | Standing house rules. Claude Code reads this automatically at the start of every session. Contents in §I.2. |
| `DECISIONS.md` | **You only** | Numbered, dated, frozen decisions. The agent reads it and may never edit it. |
| `FROZEN_RULES.md` | **You only**, after Stage 5 | The abstention rule. Nothing may alter it after the freeze date. |
| `OPEN_QUESTIONS.md` | Agent appends, **you resolve** | Every decision the agent *wants* to make goes here as a proposal. It never resolves its own entries. |
| `STAGE_LOG.md` | Agent appends | Append-only: what ran, when, inputs, outputs, result in one line. Never edited, only appended. |
| `results/` | Agent writes | Named output files per the output contracts. |

`DECISIONS.md` starts with the Stage 0 content — the ten protocol edits, the three standing
checks, the four kill criteria, and the declared error tolerance. Nothing is a decision until
it is in this file with a number and a date.

### I.2 `CLAUDE.md` — paste this into the repo root verbatim

```markdown
# Regioneer — standing rules for this repository

## What this project is
Regioneer answers one question: given a target species, a declared or habitat-supplied
neighbour panel, and assays the user can run, can these organisms be told apart — and if the
reference data is too thin to say, refuse and say why.

It is NOT a region recommender. The ranking product is closed. Learned representations are
closed. Do not reopen either.

## Before doing anything
1. Read `DECISIONS.md`. Everything in it is frozen.
2. Read `OPEN_QUESTIONS.md`. If your task depends on an unresolved entry, STOP and say so.
3. Confirm in one line which stage activity you are executing. If the request does not name
   one, ask which.

## Decisions you may never make
- Choosing or changing a threshold, tolerance, cutoff, or sample size.
- Declaring a hypothesis supported, closed, confirmed, or refuted.
- Changing an estimand, endpoint, unit of analysis, or evaluation regime.
- Choosing which sampling frame a result is computed on.
- Adding, removing, or substituting a method, model, baseline, or dependency.
- Deciding that a result is "good enough" or that a discrepancy "doesn't matter".
- Touching the locked test set for any reason.

If the task seems to require one of these, write the options to `OPEN_QUESTIONS.md` with the
evidence for each, and STOP. Do not pick one and proceed.

## Reporting rules
- Every number you report states: its unit of analysis, the frame it was computed on, the
  file it came from, and the number of observations behind it.
- A quantity measured on observed data is a MEASUREMENT. A quantity projected to unobserved
  data is an INFERENCE. Never describe one as evidence for the other.
- A null result is a null result. Never write "confirms", "decisively", or "retires" about a
  confidence interval that includes zero. State the interval and say it is inconclusive.
- If a new number disagrees with a number already in `STAGE_LOG.md`, report BOTH, state which
  computation differs and how, and STOP. Never silently supersede.
- Never report a check, refit, or comparison you did not actually run.

## Code rules
- Pure classical only. No torch, no model checkpoints, no `trust_remote_code`, no GPU.
- Amplification and read-layout failures are first-class values (`no_product`,
  `multiple_products`, `ambiguous_length`, `insert_not_covered`). Never `NA`. Never dropped.
- Every exported function's return value carries a `unit` attribute naming its unit of
  analysis.
- New dependencies require an `OPEN_QUESTIONS.md` entry first.

## Finishing
Append one line to `STAGE_LOG.md`: date, activity ID, inputs, outputs, one-sentence result.
Then stop. Do not begin the next activity.
```

### I.3 Session hygiene

- **One activity per session.** Start a fresh Claude Code session for each activity ID. Context
  carried across activities is how an assumption from 1.2 leaks into 1.4 unexamined.
- **Commit at the end of every activity**, with the activity ID in the message.
- **Never let a session span a decision.** If `OPEN_QUESTIONS.md` gains an entry, that session
  is over. Resolve it, write it into `DECISIONS.md`, start a new session.
- **The agent proposes, you dispose.** Reading a proposal costs you two minutes; unwinding a
  silently-made decision has twice cost this project a week.

### I.4 Red flags in agent output — check every return against this list

These are the actual failure signatures this project has produced, not hypothetical ones.

| Signature | What it looks like | What to do |
| --- | --- | --- |
| **Undeclared parameter** | A sample size, threshold or interval appears without its inputs stated | Ask for the inputs. If they were assumed, they are a decision — it belongs in `OPEN_QUESTIONS.md` |
| **Measurement sold as inference** | "R² = 0.96, so the method works" where both sides were computed on observed data | Ask what was held out. If nothing, the claim is about fit, not prediction |
| **Null read as confirmation** | "no advantage", "equivalent", "retires the risk" from an interval spanning zero | Require the interval and the power. A null in an underpowered regime is not evidence of absence |
| **Unit drift** | A per-species number used to make a per-panel claim; a pooled quantity bounding a per-fold one | Apply the unit check: does the unit match the decision's unit? |
| **Frame drift** | A count from a filtered set quoted as a general rate | Require the frame name on every count |
| **Round-number thresholds** | "about five", "roughly 20%", "approximately 100 blocks" | Any threshold must trace to a curve, a tolerance, or a `DECISIONS.md` entry |
| **Silent supersession** | A number quietly different from last week's with no note | Require both numbers and the diff in the computation |
| **Scope creep as helpfulness** | "I also ran…", "while I was there I…" | Fine if logged and flagged; not fine if its result is woven into the conclusion |

### I.5 Review cadence

These outputs come back here for independent critique before they are acted on:

- `STAGE1_FINDINGS.md` (sets the block target and the claim — the single highest-stakes document)
- `FROZEN_RULES.md` (before the freeze date)
- The Stage 7 locked-evaluation report (before writing)
- Any `OPEN_QUESTIONS.md` entry you are unsure how to resolve

Everything else is yours to accept.

---

## Part II — Prompt anatomy

Every activity prompt has the same six parts. If one is missing, the agent fills the gap by
choosing, which is exactly what you are trying to prevent.

1. **Scope** — the activity ID and a one-sentence objective, ending with "Do only this."
2. **Inputs** — exact file paths. Never "the data".
3. **Method** — specified tightly enough that there is no design freedom left.
4. **Output contract** — file name, format, and the columns or fields it must contain.
5. **Forbidden** — the specific wrong turns available in this task.
6. **Stop condition** — what makes the task done, and what makes it stop early.

A prompt missing part 5 is the one that goes wrong.

---

## Part III — Activities

Detail is heaviest for Stages 0–2, which are imminent. Stages 6–8 are specified as contracts
rather than prompts, because their shape depends on `STAGE1_FINDINGS.md`.

---

### A0.1 — Build the control files

**You do this, not the agent.** Create `CLAUDE.md` (§I.2 verbatim), `DECISIONS.md`,
`OPEN_QUESTIONS.md` (empty with a header), `STAGE_LOG.md` (empty with a header).

`DECISIONS.md` must contain, each numbered and dated:

- D1–D10: the ten protocol edits from implementation plan Stage 0.1.
- D11: the three standing checks (unit, leakage, frame).
- D12: the four kill criteria K1–K4.
- D13: **the declared error tolerance** — the maximum acceptable rate of wrong "resolvable"
  verdicts, and the abstention depth it implies (10% → 12.4 genomes/species, from the
  five-depth curve, R² = 0.98).
- D14: resolvability primary with the **calibration slope** as the declared target, not a
  flexible curve. Method contrast is a declared, powered secondary.
- D15: the two sampling frames, `frame_full` and `frame_eligible`, and which endpoint is
  reported on which.

**Do not delegate D13.** It is the single number every later stage inherits.

---

### A0.2 — Apply the protocol edits

**Prompt:**

```
Activity A0.2. Apply ten specific edits to 01_Regioneer_Benchmark_and_Tool_Protocol.md as a
tracked revision. Do only this — no analysis, no code.

Inputs:
  - 01_Regioneer_Benchmark_and_Tool_Protocol.md (v1.0, 7 Nov 2026)
  - DECISIONS.md entries D1-D10, which state each edit

Method: for each of D1-D10, make exactly the edit described. Preserve all surrounding text.
Where an edit changes a section's status (e.g. secondary to primary), add a one-line revision
note at the section head giving the decision number and date.

Output contract:
  - 01_Regioneer_Benchmark_and_Tool_Protocol.md at v1.1, with a revision table at the top
    listing section, decision number, and a one-phrase summary of the change
  - EDITS_APPLIED.md: one row per edit, with the before and after text of each changed passage

Forbidden:
  - Do not make any edit not listed in D1-D10, however obviously correct it seems
  - Do not reword, tighten, restructure, or "improve" any other passage
  - Do not resolve any internal inconsistency you notice; log it to OPEN_QUESTIONS.md instead
  - Do not change section numbering

Stop when EDITS_APPLIED.md has exactly ten rows.
```

**Verification:** diff the two protocol versions. Count the changed hunks. More than ten means
the agent edited something it was not asked to.

---

### A1.1 — Panel-level coverage **(run this first — half a day, decides the project's shape)**

**Resources the agent needs:** the gLM repo at `/Users/phil/Desktop/Research papers/gLM`, conda
env `glm-benchmark`, the block/panel definitions and the per-species isolate-group counts.

**Prompt:**

```
Activity A1.1. Compute panel-level reference coverage for the 20 existing gLM blocks. Do only
this.

Background you must not re-derive: the tool abstains on PANELS, not species. A panel is one
target plus its declared neighbours. Reliability is set by the panel's worst-sampled member,
because a thinly sampled NEIGHBOUR hides exactly the haplotype that would collide with the
target. Species-level coverage figures are therefore not the operative statistic.

Inputs:
  - the existing block/panel definitions in the gLM repo (locate and name the exact file in
    your output; do not guess)
  - per-species isolate-group counts as already computed for the species-level coverage table

Method:
  For each panel: record the target's isolate-group depth, the depth of every neighbour, and
  min_depth = the minimum across ALL members including the target. Then report the fraction of
  panels with min_depth >= each of 5, 12, 20, 60.

Output contract:
  results/panel_coverage.csv with one row per panel and columns:
    panel_id, target_taxon, target_depth, n_neighbours, min_neighbour_depth, min_depth,
    mean_depth, meets_5, meets_12, meets_20, meets_60
  results/panel_coverage_summary.md: the four fractions, the panel count, the source file path,
    and one sentence naming the unit of analysis and the frame.

Forbidden:
  - Do not compute or report any species-level fraction; that number already exists and is not
    what this activity is for
  - Do not interpret the result, recommend a threshold, or compare against any target figure
  - Do not exclude any panel for any reason; if a panel has missing depths, report it with
    min_depth = NA and count it separately
  - Do not model, smooth, or extrapolate

Stop when both files exist. Report the four fractions and nothing else.
```

**Verification:** `meets_12` must be ≤ the species-level 86.2%, and should fall between roughly
30% and 86%. A value above 86% means members were not all included — check that the target is in
the minimum.

**If it comes back below 30%:** kill criterion K2 is live. Do not start curation. Bring it here.

---

### A1.2 — Ragged-depth extension

**Prompt:**

```
Activity A1.2. Extend the existing subsampling grid to ragged (non-uniform) panel depths, to
determine whether the error rate among panels called resolvable tracks min_depth or mean_depth.
Do only this.

Background: the existing 8,000-evaluation grid (20 blocks x 4 spans x 5 depths x 20 reps)
subsampled EVERY species in a block to the same depth. Real panels are ragged. Which statistic
the error tracks determines the FORM of the abstention rule, which is not yet decided and which
you must not decide.

Inputs:
  - the existing subsampling script and its grid output (name the exact paths in your output)

Method:
  Hold all species in a panel at full depth except one; subsample that one species to each of
  2, 3, 5, 10, 20; rotate which species is thinned across the target and each neighbour in
  turn; 20 replicates per cell; same spans as the original grid. For each cell record the
  realised error rate among panels called resolvable, together with min_depth and mean_depth.
  Then fit two models of error on min_depth and on mean_depth respectively, and report AIC and
  out-of-sample R^2 under a 10/10 block split.

Output contract:
  results/ragged_depth.csv: one row per (panel, thinned_species, depth, span, replicate) with
    min_depth, mean_depth, called_resolvable, was_correct
  results/ragged_depth_models.md: AIC and out-of-sample R^2 for both models, the number of
    observations, and a plain statement of which statistic fits better and by how much.

Forbidden:
  - Do not recommend which statistic the abstention rule should use; report the comparison only
  - Do not alter the original uniform-depth grid or its outputs
  - Do not add further depths, spans, or model forms beyond those specified
  - If the two models are close, say they are close and give the numbers; do not break the tie

Stop when both files exist.
```

**Verification:** the row count must equal panels × members × 5 depths × 20 reps × spans. If
it is lower, cells were dropped silently.

---

### A1.3 — One-sided lower bound

**Prompt:**

```
Activity A1.3. Calibrate and test a one-sided 95% LOWER confidence bound on the ambiguity
ceiling, using the existing subsampling grid. Do only this.

Background: the operational decision is one-sided — run the assay or abstain — and the costly
error is optimism. The existing two-sided depth-keyed band failed out-of-sample (0.70-0.83
against nominal 0.95). That failure does not tell us how a one-sided bound behaves, because the
error distribution is skewed: approximately unbiased in mean but 65.2% optimistic at depth 2.

Inputs:
  - the existing 8,000-row subsampling grid

Method:
  Calibrate a 95% lower confidence bound on the ceiling, keyed on depth. Split the 20 blocks
  10/10; calibrate on one half; measure ONE-SIDED coverage on the held-out half. Repeat over
  1,000 random splits. Report the distribution of out-of-sample one-sided coverage: median,
  quartiles, and the 5th percentile.

Output contract:
  results/onesided_coverage.csv: one row per split with calibration blocks, test blocks,
    realised one-sided coverage, and n observations
  results/onesided_coverage.md: median, quartiles, 5th percentile, and a plot of the coverage
    distribution with the nominal 0.95 marked

Forbidden:
  - Do not report two-sided coverage; it is already known and is not the question
  - Do not tune the bound's form to improve coverage after seeing out-of-sample results. Fit
    the form on calibration blocks only. If you are tempted to adjust it, that is a decision —
    write it to OPEN_QUESTIONS.md and stop
  - Do not declare the method passed or failed; the pass threshold is in DECISIONS.md and
    applying it is not your task
  - Do not drop splits with extreme coverage

Stop when both files exist.
```

**Verification:** 1,000 rows. Median coverage reported, not mean. If the agent reports a single
coverage number rather than a distribution, it collapsed the split loop.

---

### A1.4 — Hierarchical partial pooling

**Prompt:**

```
Activity A1.4. Fit a hierarchical model of ceiling-estimation error with a block-level variance
component, and test the posterior predictive interval for an UNSEEN block. Do only this.

Background: a depth-keyed band is complete pooling. The diagnosis from earlier work is that the
uncertainty is block-specific, which is precisely the condition under which complete pooling
fails and partial pooling is the standard response. The deployment object is a NEW panel whose
block-specific variance is unknown by construction, so the quantity of interest is the
posterior predictive interval for a new block — not the fitted interval for an observed one.

Inputs:
  - the existing 8,000-row subsampling grid

Method:
  Fit error ~ depth with a block-level random effect on both intercept and residual variance
  (lme4 if frequentist, brms if you want the posterior predictive directly — state which and
  why in the output). Evaluate the posterior predictive interval for held-out blocks under the
  same 10/10 split scheme as A1.3, 1,000 splits. Report out-of-sample coverage AND the median
  interval width, plus the fraction of panels that would receive a confident "resolvable"
  verdict under that interval.

Output contract:
  results/hier_coverage.csv, results/hier_model.rds,
  results/hier_coverage.md with: coverage distribution, median interval width, fraction of
    panels confidently resolvable, and the model specification written out in full

Forbidden:
  - Do not evaluate the fitted interval for observed blocks and call it coverage; it must be
    the predictive interval for held-out blocks
  - Do not simplify the model to make it converge without logging the change to
    OPEN_QUESTIONS.md first
  - Do not compare against A1.3 or recommend one over the other
  - Do not state whether the contribution survives; that is a kill-criterion judgement and it
    is not yours

Stop when all three files exist.
```

**Verification:** check that held-out blocks are genuinely held out of the fit, not just out of
the coverage calculation. This is the single easiest place for leakage to enter.

---

### A1.5 — Honest coverage recount

**Prompt:**

```
Activity A1.5. Recount reference coverage on a declared, unselected frame, in two reference
tiers. Do only this.

Background: the existing 86.2% figure is largely measuring its own inclusion criterion. Those
94 species passed a screen requiring at least 10 isolates for a target and 5 for each
neighbour, so asking what fraction have at least 11 is asking a filtered population whether it
passes approximately its own filter. That number must not be quoted as a coverage estimate.

Inputs:
  - the habitat species lists produced for Stage 4, or if not yet available, STOP and say so
  - NCBI / GTDB assembly records; SILVA or equivalent curated full-length 16S references

Method:
  For each declared habitat, and separately for each of:
    Tier A    = complete genomes only
    Tier A+B  = complete genomes plus curated full-length 16S references
  count species, median depth, quartiles, and the fraction of species meeting each of
  5, 12, 20, 60.

Output contract:
  results/coverage_by_frame.csv with columns:
    habitat, tier, n_species, median_depth, q1, q3, frac_ge_5, frac_ge_12, frac_ge_20,
    frac_ge_60, source, retrieval_date
  results/coverage_by_frame.md stating, for each cell, the frame definition in one sentence.

Forbidden:
  - Do not merge the tiers into a single number
  - Do not substitute the gLM species set for any habitat frame
  - Do not fill a missing habitat list by inventing one; stop instead
  - Do not compare against the 86.2% figure or explain the difference; just report the new
    numbers with their frames

Stop when both files exist and every cell names its frame.
```

**Verification:** Tier A+B counts must be ≥ Tier A counts in every cell. If not, the tiers were
mixed.

---

### A1.6 — Assemble `STAGE1_FINDINGS.md`

**You write this, not the agent.** It is the document that sets the block target and the paper's
claim, and it is the one place where the five results are combined — which is a judgement task.

Ask the agent only for a mechanical assembly:

```
Activity A1.6. Assemble a findings table from the five Stage 1 result files. Do only this.

Inputs: results/panel_coverage_summary.md, results/ragged_depth_models.md,
  results/onesided_coverage.md, results/hier_coverage.md, results/coverage_by_frame.md

Method: extract the headline numbers from each, with their units, frames, and n.

Output contract: STAGE1_RESULTS_TABLE.md — one row per result with columns:
  activity, quantity, value, unit, frame, n, source_file

Forbidden:
  - Do not interpret, synthesise, conclude, or recommend
  - Do not state whether any kill criterion is met
  - Do not write prose beyond the table and its column definitions

Stop when the table has one row per reported quantity.
```

Then you write the findings and conclusions yourself, and bring the draft here for critique.

---

### A2.1 — Package skeleton

**Prompt:**

```
Activity A2.1. Create the Regioneer R package skeleton. Structure and stubs only — no
algorithms, no analysis.

Inputs: REGIONEER_IMPLEMENTATION_PLAN.md Stage 2.1 (layout), 2.2 (data structures),
  2.5 (CLI verbs); DECISIONS.md

Method: create the directory layout and file set exactly as listed in Stage 2.1. For each of
the six data structures in Stage 2.2, write a constructor, a validator, and a print method.
Every constructor sets a `unit` attribute naming the object's unit of analysis. All other
functions are stubs that stop("not implemented") with the activity ID that will implement them.

Output contract: an installable package; devtools::check() passes with no errors;
  tests/testthat/test-units.R verifies that every exported constructor sets `unit`

Forbidden:
  - Do not implement any algorithm
  - Do not add dependencies beyond Biostrings, data.table, jsonlite, cli, yaml, testthat
  - Do not add torch, reticulate, any model checkpoint, or any GPU-related package under any
    circumstances
  - Do not invent data-structure fields beyond those in Stage 2.2; if one seems necessary,
    write it to OPEN_QUESTIONS.md and stop
  - Do not rename the CLI verbs

Stop when devtools::check() passes.
```

---

### A2.2–A2.8 — Engine functions, one activity each

Run these as **separate sessions**, in this order, each with its own prompt built from the
template below: `references` → `primers` → `ispcr` → `haplotypes` → `collisions` → `ceiling` →
`resolve` → `abstain`.

**Template:**

```
Activity A2.x. Implement <module>.R in the Regioneer package. Do only this module.

Inputs: REGIONEER_IMPLEMENTATION_PLAN.md Stage 2.2 (data structures) and Stage 2.3
  (implementation rules); DECISIONS.md; the existing package

Method: implement the functions for <module> only. Every one of the eight implementation rules
in Stage 2.3 that applies to this module must be honoured, and you must state in your output
which of the eight apply here and how each is satisfied.

Output contract:
  - R/<module>.R
  - tests/testthat/test-<module>.R covering every applicable class from Stage 2.4
  - one line appended to STAGE_LOG.md

Forbidden:
  - Do not modify any other module
  - Do not relax or reinterpret an implementation rule because it is inconvenient; if a rule
    appears impossible as stated, write the problem to OPEN_QUESTIONS.md and stop
  - Do not represent an amplification or read-layout failure as NA, empty string, or zero
  - Do not add a fallback that silently substitutes a value for a failure
  - Do not optimise for speed at the cost of any rule

Stop when the module's tests pass and the other modules' tests still pass.
```

**The two modules that need extra scrutiny:**

- **`ceiling.R`** — the test must include the two-fold counterexample: fold 1 target `a` /
  neighbour `b`, fold 2 target `c` / neighbour `a`. The per-fold ceiling is 1.00 and the pooled
  ceiling is 0.75; the function must return the former. If the agent's implementation returns
  0.75, it has implemented the pooled version and every ceiling downstream is wrong.
- **`ispcr.R`** — check by hand that degeneracies are expanded on both strands, that the reverse
  primer is reverse-complemented for template matching, and that primer-derived bases are
  removed before anything is scored. These are the three most commonly wrong things in published
  in-silico PCR.

---

### A3–A5 — Reference layer, habitat panels, assays

Same structure. The three places to add explicit forbidden clauses:

**A3 (references):** *Do not resolve a taxonomy disagreement in whichever direction improves any
downstream number. Record both labels and flag the conflict. Do not substitute E. coli integer
coordinates for any taxon.*

**A4 (habitat panels):** *Do not choose the prevalence threshold that defines neighbour
membership — it is a DECISIONS.md entry. Do not fill a sparse habitat by borrowing species from
another habitat.*

**A5 (assays and the freeze):** *Do not propose, adjust, or round any threshold in
FROZEN_RULES.md. Your task is to write down the values from DECISIONS.md and compute what
follows from them.* After the freeze date, add to `CLAUDE.md`: *FROZEN_RULES.md is frozen as of
<date>. Any change requires a new numbered decision.*

---

### A6–A8 — Curation, locked evaluation, paper

These are specified as contracts rather than prompts, because their shape depends on
`STAGE1_FINDINGS.md`.

**A6 (curation)** — the agent builds blocks to the criteria in `DECISIONS.md`; it does not
decide how many, which frame a block belongs to, or when to stop. Standing forbidden clause:
*Do not exclude a block because it is low-haplotype. Low-haplotype blocks belong in frame_full
and are evidence for the primary endpoint.*

**A7 (locked evaluation)** — **single use.** Before it runs: tag the release, confirm
`FROZEN_RULES.md` is unchanged since its freeze date, confirm the split manifest is frozen.
Standing forbidden clause: *Do not run the locked evaluation more than once. Do not run it at
all if any file in FROZEN_RULES.md or the split manifest has changed since the freeze date — stop
and report the change.* The report must present the endpoint × regime 2×2 from implementation
plan Stage 7.3, B2 beside every accuracy, regret always paired with hit rate, and the measured
train/test exact-sequence overlap.

**A8 (paper)** — the agent drafts methods and results sections from the result files only.
Standing forbidden clause: *Do not write the introduction, discussion, or any framing claim. Do
not describe the amplicon finding as novel — it is published (doi 10.1093/ismeco/ycae034,
10.1038/s41598-023-30764-z, 10.1093/infdis/jiy508) and appears here as a replication.*

---

## Part IV — When things go wrong

| Situation | Do | Do not |
| --- | --- | --- |
| Code errors, method unchanged | Let the agent debug within the activity | Change the method to make the error go away |
| A result contradicts a stated assumption | Agent logs to `OPEN_QUESTIONS.md` and stops; you decide | Let it adapt the analysis and continue |
| A number disagrees with an earlier one | Both reported, diff in the computation identified, then you decide which stands | Accept the newer number silently |
| Required input is missing | Stop; locate it or create the activity that produces it | Substitute a proxy dataset |
| The method as specified is impossible | Agent writes the obstacle and 2–3 options to `OPEN_QUESTIONS.md`, stops | Let it improvise a fourth option and run it |
| A model will not converge | Logged as an open question with the diagnostics | Simplify silently until it converges |
| Agent proposes an extra analysis | Log it; run it later as its own activity if worthwhile | Accept it inside the current activity's conclusions |
| Agent reports a borderline result | Ask for the interval, the n, and the frame | Accept "approximately", "roughly", or "about" |
| Agent says a criterion is met | Check the criterion's text in `DECISIONS.md` yourself | Take the agent's reading of its own result |
| You are unsure whether something is a decision | Treat it as one | Resolve it inside a coding session |

**The general rule:** anything that changes what a number *means* is a decision. Anything that
changes how a number is *computed* without changing its meaning is implementation. The agent
owns the second and none of the first.

---

## Part V — Weekly rhythm

- **Monday** — pick the week's activities from the implementation plan; confirm each has a
  prompt with all six parts; confirm no activity depends on an unresolved `OPEN_QUESTIONS.md`
  entry.
- **During** — one session per activity, commit with the activity ID, check every return against
  the §I.4 red-flag list.
- **Friday** — read `STAGE_LOG.md` end to end. Resolve open questions into numbered
  `DECISIONS.md` entries with dates. Anything in the §I.5 review list comes here.

Two questions to ask at every Friday review:

1. **Did any number appear this week without a traceable origin?** That is the signature of all
   four errors this project has had.
2. **Is any date trigger on the de-scoping ladder now in the past?** If so, descend. The ladder
   exists to be used, not admired.

---

## Part VI — The one-page version

1. Create the control files. `DECISIONS.md` and `CLAUDE.md` first, before any code.
2. Declare the error tolerance yourself. 10% → 12.4 genomes/species.
3. Run A1.1 today. It is half a day and it decides whether this is a tool or a limit result.
4. Start A2.1 in parallel. The engine does not branch on Stage 1's outcome.
5. One activity per session. Commit with the activity ID. Never let a session span a decision.
6. Check every return against the red-flag list. Undeclared parameters and nulls-read-as-
   confirmations are the two that have actually cost this project time.
7. You write `STAGE1_FINDINGS.md`, `DECISIONS.md`, `FROZEN_RULES.md`, and every framing claim.
   The agent writes code, tables, and mechanical assemblies.
8. Freeze the abstention rule with a date before the locked evaluation exists.
9. Run the locked evaluation once.
10. The paper is the corrective, not the amplicon finding.
