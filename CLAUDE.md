# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

---

# Regio

neer — standing rules for this repository

*The rules below are `REGIONEER_ACTIVITY_PLAN.md` §I.2, reproduced as that document requires.
They are the user's frozen house rules; do not edit, soften, or "improve" them. Reference
material — file paths, stage map, commands — is in the second half of this file.*

## What this project is

Regioneer answers one question: given a target species, 	n these organisms be told apart — and if the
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

---

# Reference

## Where things are

```

```

| Path                                                                                       | What it is                                                                                                                                                                                                                                                                                                                                                                              |
| ------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `REGIONEER_IMPLEMENTATION_PLAN.md`                                                       | v1.0, 19 Nov 2026. Stages 0–8: scope, gates, kill criteria, package layout, data structures, the eight implementation rules, timeline. The source of truth for *what* to build.                                                                                                                                                                                                      |
| `REGIONEER_ACTIVITY_PLAN.md`                                                             | Companion runbook. The per-activity prompts (A0.1 … A8), their output contracts and forbidden clauses, the red-flag checklist (§I.4), and the review cadence. The source of truth for *how* each activity is run.                                                                                                                                                                   |
| `advise/`                                                                                | Independent critiques that produced the current scope: `viability_regioneer.md` (why resolvability replaced the method contrast), `advice_after_subsampling.md` (what the subsampling study actually failed at), `advice_estimand_decision.md`, `review_critical_path.md`, `appraisal_protocol1_regioneer.md`, `prior_art_region_choice.csv`. Background, not instructions. |
| `PAPERS/`                                                                                | The five prior-art PDFs behind `prior_art_region_choice.csv`.                                                                                                                                                                                                                                                                                                                         |
| `../gLM/Regioneer_Research_Protocol_Package/01_Regioneer_Benchmark_and_Tool_Protocol.md` | The **governing protocol**, v1.0 (7 Nov 2026). Stage 0.1 edits it to v1.1; `05_Protocol_Amendment_After_gLM.md` in the same folder is amendment 1.                                                                                                                                                                                                                              |
| `../gLM/`                                                                                | The predecessor benchmark. Holds the 20 block/panel definitions, the 8,000-row subsampling grid, and the per-species isolate-group counts that every Stage 1 activity reads. Has its own `CLAUDE.md` and `MASTER_PLAN.md`.                                                                                                                                                          |

## Control files — not yet created (as of 18 Nov 2026)

Activity A0.1 creates them, and **the user writes `DECISIONS.md`, `FROZEN_RULES.md`, and
`STAGE1_FINDINGS.md`, not the agent.** Until then, rule 1 above has nothing to read: say so
and stop rather than proceeding on assumed decisions.

- `DECISIONS.md` — D1–D15: the ten protocol edits, three standing checks, four kill criteria,
  the declared error tolerance (D13), the estimand/target declaration (D14), the two frames (D15).
  Agent may read, never edit.
- `OPEN_QUESTIONS.md` — agent appends proposals; only the user resolves them.
- `STAGE_LOG.md` — append-only run log.
- `FROZEN_RULES.md` — the abstention rule, written after Stage 5 and immovable after its freeze date.
- `results/` — named output files per each activity's output contract.

## Current state

Documents only — no code, no `results/`, no R package yet. The next two actions, per
implementation plan "The order that matters most": **A1.1** (panel-level coverage on the 20
existing gLM blocks — half a day, decides whether this is a tool or a limit result) and
**A0.1/0.4** (the control files and the declared error tolerance). A2.1 starts in parallel;
the engine does not branch on Stage 1's outcome.

## Stage map

| Stage | What it produces                                                                                                                                                  |
| ----- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0     | Decisions locked in `DECISIONS.md`; protocol edited to v1.1                                                                                                     |
| 1     | Feasibility on data in hand — `panel_coverage`, `ragged_depth`, `onesided_coverage`, `hier_coverage`, `coverage_by_frame`, then `STAGE1_FINDINGS.md` |
| 2     | The `regioneer` R package and its engine (layout in implementation plan §2.1)                                                                                  |
| 3     | Reference layer — `reference_store`, manifest, exclusion log, taxonomy crosswalk                                                                               |
| 4     | Habitat-conditioned neighbour panels — "this is the product"                                                                                                     |
| 5     | Assay layer, then `FROZEN_RULES.md` with a freeze date                                                                                                          |
| 6     | Curated evaluation set, in both declared frames (the long pole)                                                                                                   |
| 7     | Locked evaluation — **single use**                                                                                                                         |
| 8     | Paper and release                                                                                                                                                 |

Stage 1 decides what Regioneer may *claim* and how many blocks Stage 6 must curate; nothing in
Stages 2–4 depends on its answers.

## Commands

Nothing is runnable yet. What the plans commit to:

- **Stage 2 package** (R; deps Biostrings, data.table, jsonlite, cli, yaml, testthat only):
  `devtools::check()` passing with no errors is the A2.1 gate, and each A2.x module stops when
  its own `tests/testthat/test-<module>.R` passes *and* the other modules' tests still pass.
  Any `lme4`/`brms` fit from Stage 1.4 is offline — only fitted coefficients ship, in
  `inst/extdata/`.
- **CLI verbs** (implementation plan §2.5, names fixed): `references build`, `panels validate`,
  `panels suggest`, `assays extract`, `resolve`, `benchmark run`, `recommend`. `resolve` is the
  engine; `recommend` is `resolve` plus tie-set and constraint filtering.
- **Stage 1 re-analyses** run against the gLM repo at `../gLM` in conda env `glm-benchmark`.
  Locate and name the exact input paths in the output; do not guess them.
- Build the analysis *inside* the package from Stage 2 onward — standalone scripts then
  packaging means writing it twice.

## Two things that are easy to get wrong

- **The ceiling is per-fold, not pooled.** Test with the two-fold counterexample: fold 1 target
  `a` / neighbour `b`, fold 2 target `c` / neighbour `a` → per-fold 1.00, pooled 0.75. The
  function must return 1.00. A pooled implementation makes every downstream ceiling wrong.
- **The amplicon finding is not novel.** V1-containing spans beating V4 and V3–V4, and H1
  itself, are published (doi 10.1093/ismeco/ycae034, 10.1038/s41598-023-30764-z,
  10.1093/infdis/jiy508). It appears here as a replication inside a methodological
  contribution. The claim is the corrective: published region advice does not transport across
  habitats, resolvability is collision-dominated with a habitat-determined neighbour set, and
  the unmeasured train/test exact-sequence overlap (92% in this class of evaluation) explains
  why individual studies looked conclusive.
