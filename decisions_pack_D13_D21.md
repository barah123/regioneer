# Decisions pack — D13, D16–D21, and the resolution of Q1

Paste-ready text for `DECISIONS.md`, plus the reasoning behind the two entries that are genuine
judgement calls rather than transcriptions. **D13 is yours and is blocking today.**

---

## 0. First, a correction on provenance — and a new control rule

The agent reports that the complete-genome figures "appear nowhere in gLM's artifacts — they
exist only inside `advice_dataset_provenance.md` itself." The first half is right; the second is
not, and the distinction changes what to do.

Those numbers came from **its own prior session**: it ran NCBI esearch queries for all 94
species via `/tmp/genomes.py`, wrote `/tmp/genome_counts.json`, then analysed them in
`/tmp/an2.py` to produce median 9, quartiles 4/9/22, 39.4% at threshold 12, and the
all-assembly-level comparison. My advice document reasoned *from* those results; it did not
originate them.

So:

1. **Check `/tmp` before re-querying.** `/tmp/genome_counts.json` and the all-assembly-level
   output may still exist. The scripts are reconstructable from the session transcript
   regardless, so the refit is genuinely cheap — but it is new *collection*, not re-analysis,
   which is the agent's substantive point and it stands.
2. **This is the failure mode in its purest form.** Decision-relevant numbers were computed,
   reported in conversation, used to argue for removing an entire analysis from the protocol —
   and never written anywhere durable. Within hours they had become unverifiable. That is "a
   number with no traceable origin" arriving by a route the control structure did not cover.

**Add to `CLAUDE.md`, under Reporting rules:**

```
- Any number that informs a decision is written to results/ with its inputs, method and
  retrieval date, in the SAME session that computes it, and logged in STAGE_LOG.md. A number
  that exists only in conversation does not exist. If you are about to report a number you
  have not written to a file, write it first.
```

**And add activity A1.0 (do it before A1.1):** recover or re-run the NCBI counts and persist
them as `results/genome_counts_by_species.csv` with columns `species, complete, chromosome,
any_level, deposits_16S, query_date, query_string`. One session, no interpretation.

---

## 1. Q1 — which frame A1.1 runs on

**Resolution: option (c), both, as two separately framed tables.**

Three reasons:

1. **A1.1's purpose is a mapping, not a rate.** It exists to convert species-level coverage into
   panel-level coverage — the fraction of panels whose *worst* member clears threshold. That
   conversion factor is what is unknown (it sits somewhere between 30% and 86%). A conversion
   factor is far less frame-sensitive than a rate, and A1.1 is forbidden from quoting a rate
   anyway.
2. **The locked-test objection does not reach this activity.** What D17 forbids is those blocks
   becoming Regioneer's *evaluation* set, and what would compromise gLM is re-mining its
   outcomes. A1.1 counts how many genomes exist per species. It fits nothing, predicts nothing,
   and consumes no outcome information. Counting reference depth is a provenance query, not an
   evaluation. The blocks remain barred from Regioneer's test set by D17 regardless, so there
   is no additional exposure.
3. **Running both is one extra query and makes the frames comparable.** Having the number in two
   frames is strictly more informative than having it in one, at trivial cost.

**One precision the agent should check before over-reading the comparison.** Option (b)'s
phase-2 development blocks were very likely subject to the *same* ≥10/≥5 isolate screen — they
are part of the same study. If so, the (a) versus (b) difference measures **sampling variation
between block sets, not the screen effect**, and must not be presented as a bias estimate. The
genuine unscreened comparison arrives only at A1.5. Confirm the screening status of the phase-2
blocks and state it in the output; if they were screened identically, label the comparison a
replication.

**Deferring (option d) is the one wrong answer.** A1.1 is the gate on whether this is a tool or
a limit result. Deferring it to Stage 4 means curation scope gets fixed before the gating number
exists, which is the exact ordering failure the implementation plan was built to prevent.

---

## 2. D13 — the error tolerance. **Yours, and blocking.**

### Declare it before A1.1 runs, not after

There is an apparent circularity — the tolerance determines the depth threshold, and A1.1 tells
you what that threshold costs in coverage. The resolution is firmly one-directional: **declare
the tolerance blind to the coverage it implies.** Choosing it after seeing coverage means
choosing the tolerance that makes the coverage look acceptable, which is precisely the
"threshold selected to flatter the result" failure this project has already caught once.

So D13 is not merely first in sequence; it is first *on principle*, and it blocks A1.1 today.

### The three candidates

| tolerance | depth required | screened-set species coverage | complete-genome coverage | assessment |
| ---: | ---: | ---: | ---: | --- |
| 15% | 4.8 | 95.7% | 69.1% | Hard to defend. A tool whose selling point is refusing to guess, wrong about one verdict in seven |
| **10%** | **12.4** | **85.1%** | **39.4%** | **Recommended** |
| 5% | 62.8 | 52.1% | 12.8% | Unreachable. Refuses on half of even a set selected for good sampling |

**Recommended text:**

> **D13** (19 Nov 2026). The maximum acceptable rate of wrong "resolvable" verdicts is **10%**.
> From the five-depth error curve (R² = 0.98, fitted on the gLM-screened frame, one 16S sequence
> per organism) this corresponds to a reference depth of **12.4 independent organisms per
> species**. This tolerance was declared before panel-level coverage was computed, and may not
> be revised in response to a coverage result. Any revision requires a new numbered decision
> stating what new evidence justifies it.

That last sentence is the load-bearing one. Without it the tolerance drifts to whatever the data
supports, and the abstention rule becomes decorative.

---

## 3. D16–D19 — transcriptions, safe to adopt as written

> **D16** (19 Nov 2026). *Asset provenance.* gLM findings are cited, never re-derived. The
> 8,000-row subsampling grid is imported for activities A1.2–A1.4 only, with the frame label
> `gLM-screened` on every output. The 20 gLM grid blocks are development-only. The reference
> store is rebuilt under a Regioneer manifest.
>
> **D17** (19 Nov 2026). No gLM block enters Regioneer's evaluation set. Evaluation blocks are
> sampled from a declared habitat frame without the ≥10 target / ≥5 neighbour isolate screen,
> deliberately including low-depth and low-haplotype species, which are evidence for the primary
> endpoint rather than curation failures.
>
> **D18** (19 Nov 2026). Before any Stage 1 result is written up, confirm and record whether the
> 20 grid blocks intersect `phase4_locked_test/test_blocks.json`, and record the result in
> `STAGE_LOG.md` whichever way it falls.
>
> **D19** (19 Nov 2026). Every coverage, depth or abstention number states its frame.
> `gLM-screened` is an explicit frame name and a number carrying it may never be quoted as a
> general rate.

---

## 4. D20 — revised in light of the agent's feasibility finding

The original wording ("retained pending the refit") would create an indefinite hold now that the
refit is known to require new collection rather than re-analysis. Give it an owner, a method and
a date:

> **D20** (19 Nov 2026). *Copy-aware analysis is retained, as a restricted sub-analysis, pending
> activity A1.7.* The 39.4%-at-depth-12 figure applies an error curve fitted where each organism
> contributed one 16S sequence to a tier where each organism contributes its full copy set, so
> the curve is conservative there and the equivalent threshold is below 12. A1.7 refits the error
> curve on the complete-genome tier using full copy sets, measuring the effective multiplier
> (between 1× and 5–7×, since within-genome copies are correlated) rather than assuming it. If
> A1.7 has not run by **<date, suggest +3 weeks>**, copy-aware analysis descends to Tier 2 of the
> de-scoping ladder and the main claim is made on the haplotype calculation alone.

A1.7 is a new Stage 1 activity. Its inputs are `results/genome_counts_by_species.csv` from A1.0
plus the extracted copy sets; it is **not** a re-analysis of the existing grid, and the activity
prompt must say so, or the agent will look for it on disk and stop.

---

## 5. D21 — new, from §0

> **D21** (19 Nov 2026). Any number that informs a decision is persisted to `results/` with its
> inputs, method and retrieval date in the same session that computes it, and logged in
> `STAGE_LOG.md`. Numbers reported only in conversation are not evidence and may not be cited in
> any decision, memo or manuscript.

---

## 6. What unblocks what

| Blocked item | Needs | Who |
| --- | --- | --- |
| A1.1 | D13 declared | **You, today** |
| A1.1 | Q1 resolved → option (c) | Resolved above |
| A1.2–A1.4 | nothing — frame is `gLM-screened` by definition | Runnable now |
| A1.0 | nothing | Runnable now, run before A1.1 |
| A1.5 | habitat species lists (Stage 4) | Correctly blocked |
| A1.7 | A1.0 complete | After A1.0 |
| A0.2 | D1–D10 numbered in `DECISIONS.md` | You, transcription from implementation plan §0.1 |

Order for today: write `DECISIONS.md` with D1–D13 and D16–D21 → run A1.0 → run A1.1 on both
frames → A1.2 and A1.3 in parallel sessions.

The agent was right to hold A1.1 and right to log four options instead of picking one. It was
also right that D20 was underspecified. Both are the structure doing its job.
