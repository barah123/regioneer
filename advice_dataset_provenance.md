# Should Regioneer start from new data, importing nothing from gLM?

**No to a clean break, and no to a blanket import.** The question has a wrong shape: the gLM
project holds four different kinds of asset, and they have four different right answers. Decide
per class, write the decision into `DECISIONS.md`, and the question stops recurring.

There is also a correction below to the complete-genome conclusion, which I think is premature
in a way that matters for exactly this decision.

---

## 1. Four asset classes, four rules

| Asset | Rule | Why |
| --- | --- | --- |
| **Findings** — the error-vs-depth curve, 92% exact overlap, collision-dominated difficulty, the method-contrast nulls | **Cite, never re-derive** | These are published (or in-press) results of a completed study. They are prior work you happen to own. Re-deriving them in Regioneer wastes months and gains nothing; importing them as *data* confuses a result with an input |
| **The 8,000-row subsampling grid** | **Import, for A1.2–A1.4 only, with the selection caveat stamped on every output** | A1.2/A1.3/A1.4 are *defined* as re-analyses of this grid. "Import nothing" is simply incompatible with Stage 1 as planned. But every output must carry the frame label |
| **The 20 blocks / panel definitions** | **Development set at most. Never Regioneer's evaluation set.** | Two independent reasons, §2 below |
| **Reference store, extraction code** | **Rebuild under Regioneer's own manifest**, reusing sequences only where provenance is recorded | The gLM store was built for 31–107 nt spans with no primers. Regioneer's unit is the assay. Different tiering, different QC, different taxonomy version |

## 2. The one thing that genuinely must be new: the evaluation panel set

### 2.1 The screen is the problem, and it bites precisely where Regioneer's claim lives

Those 94 species passed a screen requiring **≥10 isolates for a target and ≥5 for each
neighbour**. Look at what the deposit-tier coverage table then reports: 100% of species at
threshold 2, 95.7% at 5, 85.1% at 12 — barely above the ≥10 target screen itself. **That table
is substantially reporting its own inclusion criterion**, which is why it should not be quoted
as a coverage estimate at all.

This is not a general nicety about selection bias. Regioneer's central claim is *when the tool
must abstain* — which is a claim about the coverage distribution. **You cannot make a claim
about the coverage distribution on a set selected for good coverage.** Inheriting those blocks
means every abstention-rate number in the paper is an upper bound that a reviewer will spot in
one reading.

### 2.2 The locked-test entanglement

Your agent flagged this correctly and should be commended for stopping rather than proceeding:
`phase4_locked_test/test_blocks.json` is gLM's locked test set. If any of the 20 grid blocks
resolve to it, and those blocks later become Regioneer's evaluation set, then:

- Regioneer has no clean held-out data, because those blocks have been looked at repeatedly
  throughout the gLM analysis and all of this project's re-analyses; and
- the gLM manuscript's own locked-test claim is weakened retroactively if the same blocks are
  mined further under a different banner.

**Resolve this before anything else.** It is a provenance query, not a study.

### 2.3 What "new" means concretely

Not new sequences from nowhere — new **sampling**. Regioneer's blocks are drawn from a declared
frame (species present in a declared habitat) **without the ≥10/≥5 screen**, deliberately
including low-depth and low-haplotype species, because those are the evidence for the primary
endpoint rather than curation failures. Reuse of an individual species or sequence that happens
to also appear in gLM is fine and expected — what must not be reused is the *selection*.

## 3. Correction: dropping the copy-aware calculation is premature

The conclusion that copy-aware analysis "has to come out of the main claim" rests on comparing
a median of 9 complete genomes against a threshold of 12. Two problems.

### 3.1 The threshold was derived in a different information regime

The error curve was fitted by subsampling **isolate groups where each organism contributes one
16S sequence**. In the complete-genome tier, each organism contributes **its entire copy set** —
typically five to seven 16S sequences for many taxa. Organism count is the same unit on both
sides, so the comparison is not wrong in its axis; but the *information per organism* is several
times greater in the genome tier.

A curve fitted where one organism yields one sequence, applied to a tier where one organism
yields its full copy set, is **conservative**. The equivalent threshold in the genome tier is
lower than 12, possibly much lower, and 39.4% is correspondingly pessimistic.

**The fix is a measurement, not an argument:** refit the error curve on the complete-genome
tier, subsampling organisms and using full copy sets, and read the 10%-tolerance threshold off
*that* curve. One query's worth of work against a conclusion that would remove a whole analysis
from the protocol. Do not drop copy-aware analysis until this is run.

Note the within-genome copies are highly correlated — they are the same organism — so the
effective gain is between 1× and 5–7×. That is exactly a design-effect question of the kind this
project has already handled twice. Measure the effective multiplier; do not assume either end.

### 3.2 An inversion worth noticing: the worst-looking number is the most trustworthy one

The screen selected on **16S isolate count**. It did not select on complete-genome count —
those are correlated with it, not constrained by it. So:

- deposit-tier coverage (85.1%) is **near-tautological**, since the screen almost guarantees it;
- any-assembly coverage (87.2%) inherits the same correlation;
- **complete-genome coverage (39.4%) is the least contaminated of the three**, because nothing
  in the screen required a complete genome to exist.

The number that looks like bad news is the one closest to honest. It still overstates — well
studied species tend to have both kinds of record — but far less than the other two. When the
honest recount (A1.5) runs on an unscreened frame, expect the deposit figure to fall a long way
and the complete-genome figure to fall less.

### 3.3 Where I agree

The draft-assembly analysis is right and well argued: short-read assembly collapses
near-identical repeats, so a draft reports one copy where the organism carries seven, and §6.1
already warns against reading absence of assembled rRNA as biological absence. Drafts add depth
in the dimension you already have covered and are unreliable in the dimension where you are
short. Adding chromosome-level assemblies buys 39.4% → 41.5%, which is not worth a tier.

So the two-calculation split is the right structure. What is premature is *which side of it the
protocol's copy-aware analysis falls on*.

## 4. Decisions to write into `DECISIONS.md` now

- **D16 — Asset provenance.** Findings cited; subsampling grid imported for A1.2–A1.4 only with
  the frame label on every output; gLM blocks are development-only; reference store rebuilt
  under a Regioneer manifest.
- **D17 — No gLM block enters Regioneer's evaluation set.** Blocks are sampled from a declared
  habitat frame without the ≥10/≥5 screen, deliberately including low-depth species.
- **D18 — Locked-test check.** Before any Stage 1 result is written up, confirm and record
  whether the 20 grid blocks intersect `phase4_locked_test/test_blocks.json`.
- **D19 — Every coverage, depth or abstention number states its frame**, with "gLM-screened" as
  an explicit frame name that may never be quoted as a general rate.
- **D20 — Copy-aware analysis is retained pending the refit in §3.1**, not dropped.

## 5. What this costs

Rebuilding the panel set adds roughly 2–3 weeks to Stage 6 and nothing to Stages 1–5 — Stage 1
runs on the imported grid regardless, and Stages 2–5 are code and reference-layer work that
never touched gLM's blocks. Against that: every abstention number in the paper becomes
defensible rather than an upper bound, and the locked-test entanglement disappears.

That is the right trade. The alternative is discovering it in review.

## 6. On the agent's conduct here

Worth noting, because it is the control structure working as designed: it located and named
every input file rather than assuming; it refused to proceed past a missing habitat list; it
flagged the locked-test risk as something to log rather than resolve; and when its own earlier
reassurance was contradicted by new data, it said so directly. That is the behaviour the
`CLAUDE.md` rules were written to produce.

The one thing to tighten: it drew a scope conclusion — "copy-aware has to come out of the main
claim" — which under the house rules is a decision, not a finding. It belongs in
`OPEN_QUESTIONS.md` with the options, which is exactly what §3.1 now resolves it into.
