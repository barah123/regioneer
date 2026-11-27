# Regioneer — implementation plan

**Version:** 1.0, 19 November 2026
**Supersedes:** the critical-path sketch and amendment 1's decision list
**Governing document:** `01_Regioneer_Benchmark_and_Tool_Protocol.md` v1.0, as amended by the
edits named in Stage 0

---

## What Regioneer is, as of now

**Regioneer answers one question:** given a target species, a declared or habitat-supplied
neighbour panel, and a set of assays the user can actually run, *can these organisms be told
apart — and if the reference data is too thin to say, refuse and say why.*

It is not a region recommender. The ranking product is dead: region choice carries 0.57–0.65 pp
of regret at a 37–44% best-region hit rate, and difficulty is governed by whether target and
neighbour share an identical observed amplicon, not by graded sequence divergence. H3 is dead
for frozen representations. **H1 is alive and confirmed** — the preferred assay varies by panel,
which is precisely why the answer must be computed per case rather than looked up.

**The scientific claim is a corrective, not a recommendation.** Published region advice does not
transport across habitats (V1–V3 for plant-associated genera, V1–V2 for respiratory, V4 for
vaginal); the mechanism is that resolvability is collision-dominated and the neighbour set is
habitat-determined; the 92% train/test exact-sequence overlap in this class of evaluation
explains why individual studies looked more conclusive than they were. Regioneer is the
instrument that follows from that claim.

**Non-goals for v1** (carried from §4, plus what this project has since cut): clinical
diagnosis; abundance; strain ID; universal primer design; learned representations of any kind;
a Shiny interface; prospective wet-lab validation.

---

## Stage 0 — Lock the decisions. **1 day. Do this before writing code.**

These are all settled by prior analysis; this stage is recording them so they stop being
re-litigated.

### 0.1 Protocol edits (make them in the v1.0 document, as a tracked revision)

| § | Edit |
| --- | --- |
| §11.3 | Compute `A_ceiling` **per evaluation fold** using that fold's weights, then aggregate by the same nested-mean scheme as U. Add one sentence: the whole-population ceiling is a descriptive property of the reference library and bounds nothing. |
| §7.2 | Replace "≥5 distinct genome/isolate groups per species" with a **two-part, assay-dependent** criterion: (a) isolate groups per species, (b) **distinct observed-amplicon haplotypes per species at the evaluated assay**. State that a block may be eligible at V1–V3 and ineligible at V4. |
| §7.1/§7.2 | Declare **two sampling frames**: `frame_eligible` (diversity-curated, for any method contrast) and `frame_full` (all blocks including ≤4-haplotype ones, for resolvability and abstention). Low-haplotype blocks are data, not curation failures. |
| §9.3 → new Gate 6 | No generalisation claim from an evaluation whose train/test exact-sequence overlap has not been measured and reported. Promote the existing §9.3 reporting requirement to blocking. |
| §10.1 | Require **B2's exact-match score printed adjacent to every headline accuracy** as the leakage diagnostic, not buried in a baselines table. |
| §10.2 | Reduce to one frozen reference encoder plus the random-projection control, held in a separate analysis repo. Not a runtime dependency. |
| §11 | Primary endpoint: **per-panel resolvability with abstention**. Secondary: U and recommendation regret, reported with top-k hit rate always paired. |
| §15 | Output a **tie-set** (assays statistically indistinguishable under the 0.01 tolerance) plus an abstention flag, not a rank. |
| §16 | Insert the de-scoping ladder (Stage 8.4 below) with date triggers. |
| §18 | Record that the "classical methods win" branch is taken, and that this means a pure-classical runtime. |

### 0.2 Standing checks to add to the protocol

1. **Unit-of-analysis check.** Every reported quantity states its unit and confirms it matches
   the unit of the decision it informs. Three binding errors in this project have been unit
   mismatches (pooled ceiling vs per-fold accuracy; isolate groups vs haplotypes; species
   coverage vs panel coverage). This check catches all three.
2. **Leakage check.** Every accuracy is reported beside B2.
3. **Frame check.** Every count states which frame it was computed on.

### 0.3 Kill criteria, written down now

- **K1** — If no estimator produces a one-sided lower bound with out-of-sample coverage ≥ 0.93
  (Stage 1.3/1.4), Regioneer ships a point estimate with a depth-keyed abstention rule and the
  statistical contribution is replaced by the limit result. *The tool still ships.*
- **K2** — If panel-level coverage at the declared error tolerance is below 30% on an unselected
  frame (Stage 1.1/1.5), the deliverable is a limit result plus a calculator, not a service.
- **K3** — If no independent empirical tier (mock community with primer metadata) can be
  secured, cap all claims at in-silico and say so in the title.
- **K4** — If fewer than 20 blocks survive curation in `frame_full`, report a case series under
  §7.1's own instruction and make no population claim.

### 0.4 Declare the error tolerance

Pick one now and write it into §15: **the maximum acceptable rate of wrong "resolvable" verdicts.**
From the five-depth curve (R² = 0.98), this fixes the abstention depth:

| tolerance | genomes/species required |
| ---: | ---: |
| 20% | 2.5 |
| 15% | 4.8 |
| **10%** | **12.4** |
| 5% | 62.8 |

**Recommendation: 10%.** 15% is hard to defend for a tool whose selling point is refusing to
guess; 5% requires depth that most species do not have. This number propagates into every
later stage — do not leave it open.

---

## Stage 1 — Settle feasibility on data already in hand. **1 week. No new curation.**

Five computations on the gLM outputs and the existing 20 blocks. Every one is a database query
or a re-analysis of the 8,000-row subsampling grid. **Nothing in Stage 2–4 depends on the
answers** — the engine is identical either way — so Stage 2 can start in parallel. What Stage 1
decides is what Regioneer is allowed to *claim*, and how many blocks Stage 6 must curate.

### 1.1 Panel-level coverage (half a day) — **run this first**

For each of the 20 existing panels, compute `min_depth` = the smallest number of isolate groups
across *all* panel members (target and every neighbour), then the fraction of panels where
`min_depth ≥ 12`.

Rationale: the tool abstains on panels, not species. A thinly sampled *neighbour* hides exactly
the haplotype that would collide with the target, so reliability is set by the panel's worst
member. Species-level coverage of 86.2% at the 10% tolerance maps to panel coverage anywhere
between 30% (independent members, 7 neighbours) and 86% (perfectly correlated depth).

**Deliverable:** `results/panel_coverage.csv` — one row per panel with target depth, min
neighbour depth, `min_depth`, and verdict at thresholds 5/12/20/60.
**Gate:** if panel coverage at 12 is below 30%, K2 is triggered early and Stage 6 is rescoped
before any curation spend.

### 1.2 Ragged-depth extension of the subsampling grid (1–2 days)

The existing grid subsampled every species in a block to the *same* depth. Real panels are
ragged — a target at 100 beside a neighbour at 3. Whether the error rate tracks `min_depth`,
`mean_depth`, or something between is untested, and it determines the **form** of the abstention
rule.

Procedure: hold all but one species at full depth; subsample the remaining species to
2/3/5/10/20; rotate which species is thinned (target vs each neighbour); 20 replicates. Regress
the realised error on `min_depth` and on `mean_depth`; compare AIC and out-of-sample R².

**Deliverable:** `results/ragged_depth.csv` plus a one-page note stating which statistic the
abstention rule keys on.
**Why it matters:** if error tracks the minimum, the rule is "abstain if any member is below
threshold" and 1.1's table is the right analysis. If it tracks the mean, a deep target partly
compensates for a thin neighbour and coverage is materially better.

### 1.3 One-sided lower bound (1–2 days)

The decision is one-sided — run the assay or abstain — and the costly error is optimism. At
depth 2 the errors are ~unbiased in mean but 65.2% optimistic, i.e. skewed. A symmetric 95%
band is the wrong instrument, and its failure (0.70–0.83 out-of-sample) does not tell you how a
one-sided bound behaves.

Procedure: on the existing 8,000-row grid, calibrate a 95% **lower confidence bound** on the
ceiling, keyed on depth. Split blocks 10/10, calibrate on one half, measure one-sided coverage
on the other. Repeat over all 184,756 splits or a 1,000-split random subsample; report the
distribution of coverage, not a point.

**Deliverable:** `results/onesided_coverage.csv` + coverage plot.
**Pass:** median out-of-sample one-sided coverage ≥ 0.93.

### 1.4 Hierarchical partial pooling (2–3 days)

A depth-keyed band is complete pooling. The diagnosis "uncertainty is block-specific" is exactly
the condition under which complete pooling fails and partial pooling is the standard response.

Procedure: fit a hierarchical model with a block-level variance component and depth as a fixed
effect (`lme4`, or `brms` if you want the posterior predictive directly). Evaluate the
**posterior predictive interval for a new, unseen block** — that is the deployment object, since
a new panel's block-specific variance is unknown by construction. Measure out-of-sample coverage
on held-out blocks as in 1.3.

**Deliverable:** `results/hier_coverage.csv`, model object, coverage plot.
**Pass:** out-of-sample coverage ≥ 0.93 **and** the interval is narrow enough that ≥ 30% of
panels receive a confident "resolvable".
**If it covers but is too wide to be useful:** that is a publishable limit result —
*resolvability cannot be certified from reference data below N genomes per species* — and it
becomes a headline finding rather than a disappointment.

### 1.5 Honest coverage recount (2 days)

The 86.2% figure is largely measuring its own inclusion criterion: the 94 species passed a
screen requiring ≥10 isolates for a target and ≥5 for each neighbour, so asking what fraction
have ≥11 is asking a filtered population whether it passes approximately its own filter.

Redo it on a **declared, unselected frame**, in two tiers:

- **Tier A** — complete genomes only, as §6.1 requires for copy-complete analysis.
- **Tier A+B** — complete genomes plus curated full-length 16S references. The collision
  calculation needs 16S sequences, not assemblies, so Tier B is admissible here with a
  copy-variation caveat attached. Do not pre-concede to the narrower frame.

Define the frame before counting. All of GTDB is one frame and gives a pessimistic number
dominated by singleton clusters; **species present in a declared habitat is the defensible
frame** and is much closer to what a user brings. Use the same habitat survey data that Stage 4
needs — the two tasks share their input.

**Deliverable:** `results/coverage_by_frame.csv` — species count, median depth, and fraction
≥ 12 for each (habitat × tier) cell.

### Stage 1 exit

Write `STAGE1_FINDINGS.md` recording: the abstention statistic (min vs mean), whether a
calibrated lower bound exists, panel coverage at the declared tolerance, and the honest
coverage numbers. **This document sets Stage 6's block target and Stage 8's claim.**

---

## Stage 2 — Package skeleton and the core engine. **3 weeks. Starts in parallel with Stage 1.**

**Build the analysis inside the package from here onward.** §15's CLI is how Stages 5–7 are
actually executed. Writing the analysis as standalone scripts and packaging afterwards means
writing it twice.

### 2.1 Repository layout

```
regioneer/
  DESCRIPTION  NAMESPACE  LICENSE  NEWS.md
  R/
    references.R    # reference store: build, load, validate, provenance
    panels.R        # panel objects, validation, habitat defaults
    primers.R       # primer table, IUPAC expansion, 3'-end policy
    ispcr.R         # in-silico PCR, both strands, failure codes
    assays.R        # assay = primers + strand + trim + read layout
    haplotypes.R    # observed-sequence extraction, copy sets, hashing
    collisions.R    # target-neighbour collision tables
    ceiling.R       # fold-matched ambiguity ceiling, species-balanced weights
    resolve.R       # per-panel resolvability + lower bound
    abstain.R       # abstention rule
    report.R        # provenance JSON, HTML/Markdown report
    cli.R           # verb dispatch
  inst/
    extdata/primers.tsv
    fixtures/           # small redistributable panel for tests and the vignette
  tests/testthat/
  vignettes/regioneer.Rmd
```

Dependencies: Biostrings, data.table, jsonlite, cli, yaml, testthat. **No torch, no
checkpoints, no `trust_remote_code`.** If the Stage 1.4 model needs `lme4`/`brms`, it is fitted
offline and the package ships only the fitted coefficients as `inst/extdata/`.

### 2.2 Data structures — define these before writing functions

| Object | Contents |
| --- | --- |
| `reference_store` | species → isolate_group → genome → 16S copies (`seq`, `coords`, `strand`, `copy_id`), each row carrying `tier` (A/B/C), source, retrieval date, checksum, taxonomy version |
| `panel` | target taxon, neighbour taxa, habitat label, `neighbour_source` ∈ {declared, habitat_suggested}, reference counts per member |
| `assay` | forward/reverse primer with IUPAC, strand policy, trim rule, read layout (SE/PE + length), minimum merge overlap, downstream processing |
| `observation` | (genome, copy, assay) → observed insert **or** a failure code |
| `collision_table` | haplotype → named vector of species weights |
| `resolvability` | (panel, assay) → ceiling estimate, lower bound, `min_depth`, `mean_depth`, verdict |

Every returned object carries a `unit` attribute naming its unit of analysis. This is the
Stage 0.2 check, enforced in code rather than by discipline.

### 2.3 Implementation rules that are easy to get wrong

These are where most published region comparisons go astray, and they are the substance of the
rebuttal to "anyone could write this":

1. **Failure codes are first-class.** `no_product`, `multiple_products`, `ambiguous_length`,
   `insert_not_covered` are values, never `NA`, never silently dropped. A missing amplicon is
   not an empty sequence; dropping it inflates performance.
2. **Primer-derived bases are removed before any scoring.** The oligo sequence is not
   independently observed evidence about the organism.
3. **Paired-end overlap is computed after primer removal and quality trimming.** If the insert
   is not covered, **reject the configuration** — never fabricate the unsequenced middle.
4. **Copy sets, not consensus sequences.** A genome's 16S is a *set* across copies, and two
   species' copy sets can intersect even when their consensus sequences differ. Compare sets.
5. **Species-balanced weights**: 0.5 to the target, 0.5 distributed equally across neighbour
   species, so neither the number of neighbours nor one over-sequenced species dominates.
6. **Fold-matched ceiling** per §11.3 as edited.
7. **Both strands searched, IUPAC degeneracies expanded correctly, reverse primer
   reverse-complemented** for template matching, with an explicit terminal 3′ policy.
8. **`min_depth` across all panel members is recorded on every single output row.**

### 2.4 Unit tests — §15's twelve classes, written as the code is written

strand orientation; IUPAC matching; primer clipping; coordinate mapping; no amplification;
multiple copies; contradictory species labels; long/degenerate primer handling; unknown taxa;
missing metadata; output provenance; **and two added here** — ceiling fold-matching (the
two-fold counterexample: fold 1 target `a` / neighbour `b`, fold 2 target `c` / neighbour `a`
must give a per-fold ceiling of 1.00 and a pooled ceiling of 0.75, and the function must return
the former), and unit-attribute presence on every exported return value.

### 2.5 CLI verbs

```
regioneer references build   --manifest accessions.tsv
regioneer panels   validate  --panels panels.tsv
regioneer panels   suggest   --habitat infant_gut --target TAXON_ID    # new
regioneer assays   extract   --primers primers.tsv
regioneer resolve            --panel panel.yaml --assays assays.yaml   # new, the core call
regioneer benchmark run      --config study.yaml
regioneer recommend          --target TAXON_ID --neighbors ids.txt --constraints c.yaml
```

`resolve` is the engine; `recommend` is `resolve` plus the tie-set and constraint filtering.

**Stage 2 deliverable:** installable package, all unit tests passing, `resolve` working
end-to-end on the fixture panel.

---

## Stage 3 — Reference layer. **2 weeks.**

### 3.1 Build

1. Assemble the manifest per §6.2 — every genome carries accession+version, BioSample/isolate
   link, assembly level, source, retrieval date, declared and reconciled taxon, taxonomy
   version, quality flags, checksum, inclusion reason.
2. Extract 16S copies with one locked method; audit boundary accuracy with a second method on a
   subset. **Do not substitute *E. coli* integer coordinates for all taxa.**
3. Apply the §6.4 QC screen (≈1,200–1,800 nt, no unresolved bases in the evaluated observed
   sequence, consistent orientation, credible SSU annotation, no unresolved chimera flag) and
   **audit which taxa the screen excludes**.
4. Preserve genuine intragenomic variants. Separate sequence deduplication from biological
   provenance deduplication.

### 3.2 Taxonomy

Versioned crosswalk across NCBI, GTDB and SILVA, preserving synonyms and conflicts. Use
GTDB-derived species labels for the primary set, chosen before analysis; run one sensitivity
analysis under an alternative defensible taxonomy. **Never resolve a disagreement by whichever
label improves a result.** Ambiguous labels are excluded from supervised primary analyses and
retained in an explicit ambiguity audit.

**Deliverables:** `reference_store` object, `manifest.tsv`, `exclusion_log.tsv`,
`taxonomy_crosswalk.tsv`, `extraction_audit.md`.
**Gate (Gate 1):** no downstream work without a passing accession/label audit.

---

## Stage 4 — Habitat-conditioned neighbour panels. **2 weeks. This is the product.**

The circularity worth taking seriously: resolvability depends entirely on the neighbour set,
the neighbour set is habitat-determined, and a user who could enumerate their community
accurately would not need the tool. For the closed-panel clinical case (separating *S. aureus*
from coagulase-negative staphylococci) the user does know their confusers. For everything else
they do not.

**Supplying a defensible neighbour panel is the service a user cannot perform themselves.** It
is also what distinguishes Regioneer from a calculator.

1. For 4–6 declared habitats (infant gut, adult gut, oral, skin, vaginal, soil/rhizosphere),
   derive candidate neighbour sets from public community surveys — species co-occurring with
   the target above a declared prevalence threshold.
2. Record provenance per habitat: which surveys, which prevalence cut, which taxonomy version.
3. Implement `regioneer panels suggest --habitat X --target Y` returning a panel object with
   `neighbour_source = habitat_suggested` and the prevalence evidence attached.
4. Implement the **sensitivity output**: given a user's *declared* panel, report which unlisted
   congeners present in that habitat would collide at the chosen assay. This is the single most
   useful thing the tool says, and nothing else in the field says it.
5. Wire the §4 open-panel use case: queries may come from unlisted taxa, and rejection is
   evaluated rather than assumed away.

**Deliverables:** `habitat_panels/` data, `panels suggest` verb, sensitivity report section.

---

## Stage 5 — Assay layer and the abstention rule. **2 weeks.**

### 5.1 Assays

Build `primers.tsv` with oligos 5′→3′, IUPAC degeneracies, original citation, intended domain,
expected span, supported platform. **Verify every oligo against the primary record** — primer
names are not unique across variants. Start with the Track A set that matters: V4 (515F-806R),
V3–V4, V1–V3, V1–V2, and full-length as the information reference.

Run in-silico PCR under a primary strict compatibility rule plus sensitivity rules at 0/1/2
mismatches with an explicit terminal 3′ policy. Record binding coordinates, mismatches by
position, multiple-product count, amplicon length, and whether the insert is usable under each
read layout.

### 5.2 Freeze the abstention rule — **before any locked evaluation**

This is the thing most likely to be fudged under pressure, because small adjustments visibly
improve the headline. Freeze, with a stated basis, and record the freeze date:

- **Keying statistic**: `min_depth` or `mean_depth`, as determined by Stage 1.2.
- **Threshold**: the depth corresponding to the Stage 0.4 tolerance (12.4 genomes/species at
  10%).
- **Verdict set**: `resolvable` / `not_resolvable` / `insufficient_evidence`, plus a tie-set of
  assays indistinguishable under the 0.01 tolerance.
- **Bound**: if Stage 1.3 or 1.4 passed, the one-sided 95% lower bound; otherwise a point
  estimate with the depth-keyed refusal and an explicit statement that no calibrated bound is
  claimed.
- §15's proposed research thresholds (target compatibility ≥ 0.95, calibrated lower-confidence
  U ≥ 0.90) are **proposed research values, not diagnostic standards** — label them as such in
  every output.

**Deliverable:** `FROZEN_RULES.md`, committed and dated. Nothing in Stage 7 may alter it.

---

## Stage 6 — Curate the evaluation set. **4–8 weeks. The long pole.**

Scope is set by `STAGE1_FINDINGS.md`, not by this document. For orientation:

- Resolvability is a **(panel × assay)** observation, not one number per block, so sizing
  follows the design effect `ESS = N·m/(1 + (m−1)ρ)`.
- Clustering caps `ESS` at `N/ρ` regardless of how many assays you stack, so **the leverage is
  entirely in ρ**, which Stage 1 measures. Minimum blocks for ESS = 100: 30 at ρ = 0.3, 40 at
  0.4, 50 at 0.5, 60 at 0.6.
- Declare `m` deliberately — 6–8 assays per panel rather than 4 buys back roughly a third of
  the block requirement, and it costs nothing.
- Target the **calibration slope**, not a flexible curve. The curve needs roughly double and is
  how the budget blows. Declare slope-only now; a curve is a stretch goal.

Curate into the two declared frames. `frame_full` includes low-haplotype blocks — they are the
evidence for the resolvability endpoint, not curation failures. `frame_eligible` is the
diversity-curated subset, and the method contrast is quoted at **its** n, not the full frame's
(at gLM's 70% exact-disjoint rate, 72 full-frame blocks give the contrast ±1.43 pp, not ±1.21).

**Run in parallel, off the critical path:** secure Tier 2 empirical data — public mock
communities with usable primer metadata. This needs its own owner and its own date. It is the
difference between a tool and a proposal, and it is the first thing schedule pressure cuts.

**Adequacy gate (6 → 7):** if fewer than 20 blocks survive in `frame_full` with adequate
haplotype diversity and reference support, stop and report a calibrated case series under
§7.1's own instruction. Do not attempt a population claim.

---

## Stage 7 — Locked evaluation. **2 weeks. Single use.**

1. Freeze everything: splits, rules, thresholds, code version, reference snapshot. Tag the
   release.
2. Evaluate on the locked test set **once**.
3. Report the endpoint × regime grid explicitly — these are two orthogonal axes and "both
   regimes co-primary, resolvability primary" is not a well-formed statement:

   | | isolate-grouped regime | sequence-disjoint regime |
   | --- | --- | --- |
   | **resolvability + abstention** (primary) | operational claim | generalisation claim |
   | **method contrast** (secondary) | descriptive | descriptive |

   Say "dual primary with distinct estimands", and state that no multiplicity adjustment is
   needed *because* the claims differ — and conversely that neither regime's result may be used
   to support the other's claim.
4. Report regret and top-k hit rate **always paired**, with the note that low regret at a low
   hit rate means the choice rarely matters, not that the recommender is accurate.
5. Print B2's exact-match score beside every accuracy.
6. Report the measured train/test exact-sequence overlap (Gate 6).

---

## Stage 8 — Paper and release. **4 weeks.**

### 8.1 The paper is the corrective

Do **not** lead with "V1-containing spans beat V4 and V3–V4". That is published: Costa et al.,
*ISME Communications* 2024, doi 10.1093/ismeco/ycae034, report V1–V3 preferable to V3–V4 across
16 plant-associated genera, note genus-specific detection biases, and describe a blueprint for
per-genus region selection — i.e. that one paper contains the amplicon finding, H1, and the
Regioneer concept. doi 10.1038/s41598-023-30764-z found V1–V2 best for respiratory bacteria;
doi 10.1093/infdis/jiy508 found V4 best for vaginal species-level ID.

Lead instead with: **published region recommendations do not transport across habitats; the
mechanism is collision-dominated resolvability with a habitat-determined neighbour set; the
unmeasured train/test overlap in this class of evaluation explains why individual studies
looked conclusive; and resolvability cannot be certified below a measurable reference depth.**

Under that framing the three contradicting papers become your evidence rather than your
competition, the V1 result appears as a replication inside a methodological contribution, and
the Stage 1.4 outcome is a headline finding whichever way it goes.

### 8.2 Release

CLI plus a small redistributable fixture. Code license separate from reference-sequence and
model licenses. Archive with a persistent identifier. **No Shiny interface in v1** — add it only
after reproducibility and scientific validity are established.

### 8.3 Required artifacts

Locked protocol, accession snapshot, split files, exclusion log, dependency locks, immutable
predictions, analysis scripts, tests, runnable small example.

### 8.4 De-scoping ladder — **write this into §16 before Stage 6 starts**

Its whole purpose is to be in place before the pressure arrives.

- **Tier 1 (the defensible core, this is a complete paper):** curated blocks under the corrected
  §7.2; Track R regions and Track A assays for V4, V3–V4, V1–V3, full-length; baselines B0–B5;
  both evaluation regimes; resolvability, abstention, U, regret, hit rate; error-free plus one
  error profile.
- **Tier 2 (add if time allows):** B6 Qscore comparison; one frozen encoder as a reference arm;
  wider simulation grid; Tier 1/Tier 2 empirical data.
- **Tier 3 (defer explicitly):** prospective wet-lab validation; Shiny; additional encoders; the
  full factorial stress grid.

Attach a **date** to each descent, not a feeling.

---

## Timeline

| Stage | Duration | Can run parallel with |
| --- | --- | --- |
| 0 — lock decisions | 1 day | — |
| 1 — feasibility on data in hand | 1 week | 2 |
| 2 — package + engine | 3 weeks | 1 |
| 3 — reference layer | 2 weeks | 2 (late) |
| 4 — habitat panels | 2 weeks | 3 |
| 5 — assays + freeze rules | 2 weeks | — |
| 6 — curation | 4–8 weeks | Tier 2 data hunt |
| 7 — locked evaluation | 2 weeks | — |
| 8 — paper + release | 4 weeks | — |

**≈ 18–22 weeks to submission** for one person working on this substantially full-time, with
Stages 1–2 and 3–4 overlapped. §16's original 13–16 weeks was not a schedule for the original
scope; it is roughly right for *this* one.

---

## The order that matters most

1. **Stage 1.1 today.** Panel coverage on the 20 existing blocks is half a day and it is the
   number that decides whether there is a usable tool or a limit result.
2. **Stage 0.4 this week.** Declare the error tolerance. Every later number depends on it.
3. **Start Stage 2 immediately and in parallel.** The engine does not branch on Stage 1's
   outcome — only the `lower` field and the abstention basis do. There is no reason to wait.
4. **Stage 5.2 before Stage 7, with a date on it.**
5. **Stage 8.4 before Stage 6, not during it.**

The failure mode for this project was never a wrong result. It is twelve months of curation
with no locked-test result at the end. Stages 1 and 8.4 exist to prevent exactly that.
