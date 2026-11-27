# Drafted replacement for D31 — descent triggers instead of projected dates

**Drafted 25 November 2026.** `DECISIONS.md` is not agent-editable. This is text for you to
accept, change or reject. Nothing here has been written into `DECISIONS.md`, and D31 is
untouched.

D9 requires "a **date** attached to each descent". This draft keeps that requirement and
changes what kind of date it is: a date **stamped when the triggering event occurs**, rather
than a date **projected before it occurs**. Every descent still carries a date; none of them
carries one yet.

Numbering follows the two existing draft files. `DECISIONS.md` ends at D52;
`results/a3_2/decisions_draft_q18_q20.md` proposes D53–D55;
`results/decisions_draft_memo_batch.md` proposes D56–D60. This is **D61**.

---

## Why the projection was already wrong, measured

D31's reference schedule was derived from the implementation plan's durations with Stage 2
starting 19 November 2026. Against what the log actually records:

| stage | D31 projected exit | what `STAGE_LOG.md` records | difference |
| --- | --- | --- | --- |
| Stage 2 | 10 Dec 2026 | A2.1 19 Nov, A2.8 23 Nov; **A2.9 outstanding, blocked on Q15** | module work ~17 days early, stage not closed |
| Stage 3 | 24 Dec 2026 | A3.2 and A3.1 both began 24 Nov 2026 | started ~30 days early |
| Stage 4 | 7 Jan 2027 | A4 parts 3–5 on 23 Nov, parts 1–2 on 23 Nov 2026 | ~45 days early |
| Stage 5 | 21 Jan 2027 | `FROZEN_RULES.md` drafted provisionally 23 Nov 2026; not frozen | drafted early, exit not reached |
| Stage 6 | 18 Feb 2027 | not begun | — |

Unit of analysis: one logged activity. Source: `STAGE_LOG.md`, entries dated 18–24 November
2026. n = 60 logged entries.

**The projection erred in the direction that matters.** Four stages ran weeks ahead of it, so
dates derived from it would have left Tier 2 items standing long after the work they were
waiting on had passed, and would have descended nothing that was genuinely late. The one thing
actually blocked — A2.9, and with it Stage 2's exit — is blocked by an undeclared tolerance,
which no calendar date would have moved.

---

## D61 — D9 descent triggers, 25 November 2026

**Supersedes D31.** D31 is not edited; it stands in the record as the projection that was made
on 19 November 2026 and the reason it was replaced.

Each Tier 2 item descends **at a named project event**, and the date of descent is **recorded in
`STAGE_LOG.md` on the day that event occurs**. Until then the date field reads `not yet
triggered`. A descent is a fact about what happened, not a forecast.

| ladder item | descends at | date | backstop |
| --- | --- | --- | --- |
| Tier 2 — empirical Tier 1/Tier 2 data, the mock-community hunt | Stage 5 exit, whenever it falls. It gates K3, so it cannot wait for Stage 6 | not yet triggered | *(to be filled or struck)* |
| Tier 2 — B6 Qscore comparison | the day Stage 6 curation is half complete, measured against the declared block count | not yet triggered | *(to be filled or struck)* |
| Tier 2 — the one frozen reference encoder arm | the same event | not yet triggered | *(to be filled or struck)* |
| Tier 2 — wider simulation grid | the same event | not yet triggered | *(to be filled or struck)* |
| Tier 2 — unseen-mass estimator development (D57) | Stage 5 exit, with the mock-community hunt | not yet triggered | *(to be filled or struck)* |
| Tier 3 — wet lab, Shiny, further encoders, full factorial grid | already deferred; no event, they do not re-enter without a new decision | — | — |
| Tier 1 — the defensible core | cannot descend | — | — |

**The reference schedule is removed, not revised.** D31's projected exits for Stages 2 through 8
are deleted rather than updated, because updating them reproduces the thing that failed. Stage
exits are recorded in `STAGE_LOG.md` on the day they occur.

**Dates already spent stay spent.** D20's 10 December 2026 date for A1.7 is set by D20 and is
not changed by this decision. It is in any case satisfied: D33 records that A1.7 ran on
19 November 2026, 21 days early, and copy-aware analysis did not descend.

---

## The one weakness, stated rather than hidden

An event trigger cannot fire if the event never arrives. "Descends at Stage 5 exit" descends
nothing if Stage 5 does not exit, and the item then sits in Tier 2 indefinitely with no date
attached — which is the failure mode your memo named, a ladder that is a document rather than a
mechanism, reached by a different route.

The projection had the opposite failure: it fired on schedule regardless of whether the work was
actually late, and this project's measured history is that it fires too early.

The backstop column is the obvious repair: each item descends at its event **or** on a stop date,
whichever comes first. The stop date is a schedule decision and `CLAUDE.md` puts it outside what
I may choose. Fill the column, or strike it and accept pure event triggers.

**Stage 5 exit is the load-bearing event.** Three of the five Tier 2 items hang on it, and
Stage 5 cannot exit while `FROZEN_RULES.md` is provisional, which it is until Q15 is answered
and the keying statistic is frozen at Stage 6's exit under D29. If one backstop is filled, that
is the one.

---

## What changes outside `DECISIONS.md`

- `results/decisions_draft_memo_batch.md`, D57: the descent date I left unset for the
  unseen-mass estimator is replaced by the Stage 5 exit trigger. Updated in that file.
- `STAGE_LOG.md`: an entry is appended on the day any descent triggers, naming the item, the
  event, and the date. Nothing is appended before then.
- Nothing else in the repository carries the projected dates.
