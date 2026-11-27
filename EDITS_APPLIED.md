# EDITS_APPLIED — protocol v1.0 to v1.1

**Activity:** A0.2. **Date:** 19 November 2026. **Source:** `DECISIONS.md` D1 to D10.

Ten edits, one row each, with the before and after text of every changed passage. No other passage was reworded, tightened, restructured or renumbered. Section numbering is unchanged.

---

## D1 — section 11.3

**Change:** ceiling computed per evaluation fold, not pooled

**Before**

> This is an empirical, error-free, distribution-dependent ceiling, not a universal species-resolution bound. For a binary target task, combine all non-target labels only after defining species-balanced weights. Also report the target fraction sharing an observed sequence with any declared neighbor and cross-species collision tables.

**After**

> A_ceiling is computed **per evaluation fold**, using that fold's weights, and aggregated across folds by the same nested-mean scheme used for U in 11.1. The whole-population ceiling is a descriptive property of the reference library and bounds nothing: pooling manufactures collisions that are present in no fold, so a pooled ceiling can fall below an attainable per-fold accuracy.
> 
> This is an empirical, error-free, distribution-dependent ceiling, not a universal species-resolution bound. For a binary target task, combine all non-target labels only after defining species-balanced weights. Also report the target fraction sharing an observed sequence with any declared neighbor and cross-species collision tables.

---

## D2 — section 7.2

**Change:** eligibility becomes two-part and assay-dependent

**Before**

> A pragmatic target is at least 5 distinct genome/isolate groups per species for within-panel assessment, preferably 10 or more. Counts are not guarantees of representativeness. With too few groups to form train/development/test partitions, mark a panel as descriptive only or use it solely in a separately labeled low-reference experiment.

**After**

> Eligibility is **two-part and assay-dependent**. A species qualifies for inferential evaluation at a given assay only when both hold: (a) a declared minimum number of distinct genome/isolate groups, and (b) a declared minimum number of **distinct observed-amplicon haplotypes at the evaluated assay**. The two are different quantities, and under high exact-sequence overlap the second is the one that determines whether a panel can support a sequence-disjoint split. A block may therefore be **eligible at V1-V3 and ineligible at V4**, and eligibility is recorded per assay, never once per block. Counts are not guarantees of representativeness. With too few groups to form train/development/test partitions, mark a panel as descriptive only or use it solely in a separately labeled low-reference experiment.

---

## D3 — section 7.1/7.2

**Change:** two sampling frames declared

**Before**

> Include easy, intermediate, and intrinsically ambiguous panels. Do not exclude hard panels because methods perform poorly.

**After**

> **Two sampling frames are declared.** `frame_full` contains every block, including those with four or fewer target haplotypes. `frame_eligible` is the diversity-curated subset meeting 7.2. Low-haplotype blocks are data, not curation failures: a diversity-eligibility rule excludes exactly the intrinsically ambiguous panels this section requires be included. Every reported count states which frame it was computed on, and the assignment of endpoints to frames is fixed before analysis.
> 
> Include easy, intermediate, and intrinsically ambiguous panels. Do not exclude hard panels because methods perform poorly.

---

## D4 — section 9.3

**Change:** overlap reporting promoted to blocking Gate 6

**Before**

> Exact/reverse-complement hashes, overlap audits, relatedness measures, and pretraining exposure are separate issues.

**After**

> **Measuring and reporting train/test exact-sequence overlap is blocking, not advisory.** No generalization claim may be made from an evaluation whose overlap has not been measured and reported. This is recorded as Gate 6 in section 16. The quantity is large in this class of evaluation, invisible by default, and decisive for what the result means.
> 
> Exact/reverse-complement hashes, overlap audits, relatedness measures, and pretraining exposure are separate issues.

---

## D5 — section 10.1

**Change:** B2 printed adjacent to every headline accuracy

**Before**

> B2: exact sequence matching with explicit shared-label ambiguity and novel-sequence fallback/rejection.

**After**

> B2: exact sequence matching with explicit shared-label ambiguity and novel-sequence fallback/rejection. **B2's exact-match score is printed adjacent to every headline accuracy, not only in a baselines table.** It is the leakage diagnostic: it states how much of any reported accuracy is lookup rather than generalization, and a headline reported without it is incomplete.

---

## D6 — section 10.2

**Change:** reduced to one frozen encoder plus the random-projection control, held outside the runtime

**Before**

> Minimum useful set: one general genomic encoder (e.g. DNABERT-2 checkpoint) and species-aware DNABERT-S; optionally a compact Nucleotide Transformer or Micro16S where code/checkpoints/license and input compatibility permit. Do not include a model solely to enlarge a model table. [web:353][web:331][web:318]

**After**

> Reduced set: **one frozen reference encoder plus the random-projection control**, held in a separate analysis repository and **not a runtime dependency of the software deliverable**. A random projection of k-mer counts has scored at or above learned encoders on this task, so the learned space is doing no representational work that the control does not. Additional encoders are deprioritized on a cost-versus-evidence basis resting on that control; this is not a claim that they are refuted. Do not include a model solely to enlarge a model table. [web:353][web:331][web:318]

---

## D7 — section 11

**Change:** endpoint order: resolvability with abstention primary

**Before**

> ## 11. Endpoints and mathematical definitions
> 

**After**

> ## 11. Endpoints and mathematical definitions
> 
> **Endpoint order.** The primary endpoint is **per-panel resolvability with abstention**: whether the organisms in a panel can be told apart at a given assay, and a refusal with a stated reason when the reference data is too thin to say. U (11.1) and recommendation regret (11.2) are **secondary**, and regret is reported together with the top-k hit rate in every instance, never alone. Difficulty in this task is governed by whether target and neighbour share an identical observed amplicon rather than by graded divergence, so the method contrast explains little of the variance in accuracy and the resolvability endpoint explains most of it.
> 

---

## D8 — section 15

**Change:** output is a tie-set plus an abstention flag, never a rank

**Before**

> ## 15. Software implementation and release
> 
> Proposed commands, not existing installed functionality:

**After**

> ## 15. Software implementation and release
> 
> **Output form.** The recommendation output is a **tie-set** - the assays statistically indistinguishable from the best under the prespecified tie tolerance - together with an **abstention flag**. It is never a rank and never a bare refusal. A low regret at a low top-k hit rate means the choice rarely matters, which a tie-set states honestly and a rank does not. Any thresholds quoted in this section are proposed research values, not diagnostic standards, and are labelled as such in every output.
> 
> Proposed commands, not existing installed functionality:

---

## D9 — section 16

**Change:** de-scoping ladder inserted with a date on each descent, and Gate 6 added

**Before**

> Gate 5: no claim of experimental validation from reference-only simulation.

**After**

> Gate 5: no claim of experimental validation from reference-only simulation.
> Gate 6: no generalization claim from an evaluation whose train/test exact-sequence overlap has not been measured and reported (see 9.3).
> 
> ### 16.1 De-scoping ladder
> 
> Each descent carries a date. The ladder exists to be used, not admired.
> 
> - **Tier 1, the defensible core.** Curated blocks under the eligibility and frame rules of 7.1 and 7.2; Track R regions and Track A assays for V4, V3-V4, V1-V3 and full-length; baselines B0-B5; both evaluation regimes; resolvability, abstention, U, regret and hit rate; error-free plus one error profile. This is a complete paper on its own.
> - **Tier 2, added if time allows.** B6 Qscore comparison; the one frozen reference encoder arm; a wider simulation grid; the empirical tiers of 12.3.
> - **Tier 3, deferred explicitly.** Prospective wet-lab validation; any graphical interface; additional encoders; the full factorial stress grid. These do not re-enter without a new recorded decision.

---

## D10 — section 18

**Change:** classical branch recorded as taken; runtime is pure classical

**Before**

> If classical methods win: publish the benchmark and deploy the simpler method.

**After**

> **The classical branch is taken.** The evidence on this task places the method contrast at a small fraction of the variance that reference-specific ambiguity explains, and a random-projection control at or above the learned encoders. The consequence is recorded here: the runtime is **pure classical**. No torch, no model checkpoints, no GPU, and no remote code execution in the shipped software. Learned representations remain a separate analysis arm under 10.2, outside the runtime.
> 
> If classical methods win: publish the benchmark and deploy the simpler method.

---

## Count

Ten rows, one per decision D1 to D10.

### Hunk accounting

A diff of v1.0 against v1.1 shows **13 hunks**. A0.2's verification step says more than ten
means something was edited that was not asked for. Every hunk is accounted for here, and none
is an unrequested edit:

| diff hunk | belongs to |
| --- | --- |
| `3c3` | mandated header: version line v1.0 to v1.1 |
| `4a5,21` | mandated header: the revision table required by the output contract |
| `104a122,123` | D3, the two sampling frames, inserted in 7.1 |
| `109c128` | D2, eligibility in 7.2 |
| `163a183,184` | D4, overlap reporting promoted to blocking in 9.3 |
| `172c193` | D5, B2 printed beside every headline accuracy in 10.1 |
| `182c203` | D6, reduced encoder set in 10.2 |
| `207a229,230` | D7, endpoint order at the head of section 11 |
| `229a253,254` | D1, per-fold ceiling in 11.3 |
| `283a309,310` | D8, tie-set output in 15 |
| `314a342` | D9, Gate 6 added to the gate list in 16 |
| `315a344,351` | D9, the de-scoping ladder in 16.1 |
| `325a362,363` | D10, the classical branch in 18 |

So the thirteen are two mandated header hunks plus eleven for the ten decisions. D9 produces
two hunks rather than one because its Gate 6 line and its ladder are separated by a blank line
that already existed, which diff reports separately. No passage outside the ten decisions was
reworded, tightened, restructured or renumbered.

## Observations logged, not acted on

A0.2 forbids resolving any internal inconsistency noticed while editing. Two were noticed and are recorded here rather than fixed:

1. Section 15's command list does not include the `panels suggest`, `resolve` or `recommend` verbs that implementation plan Stage 2.5 fixes. The protocol predates them.

2. Section 14's precision planning is written against U as the primary endpoint, which D7 has now made secondary. The sample-size reasoning there has not been restated against resolvability.
