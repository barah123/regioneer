---
description: Run the D23 pre-dispatch unit check on an activity prompt before starting it
---

Before executing the activity named in $ARGUMENTS, run the D23 pre-dispatch check on its
prompt. Do not start the activity until this is done.

**1. Name the activity.** State in one line which stage activity this is. If the request does
not name one, ask which.

**2. Read the control files.** `DECISIONS.md` — everything in it is frozen. `OPEN_QUESTIONS.md`
— if the task depends on an unresolved entry, stop and say so.

**3. Check every quantity the prompt names against D11.** For each: does the prompt state its
unit of analysis? Does that unit match the unit of the decision it informs? **A prompt that
does not name a unit is defective** — log it to `OPEN_QUESTIONS.md` and ask, rather than
choosing a reading and proceeding.

Three defects found this way, each of which would otherwise have cost a full run:

- A1.4's "fraction of panels confidently resolvable" named no unit; the three available
  readings differed by 25 percentage points.
- K2's 30% named no statistic; two readings fired and two did not.
- A4's prevalence threshold was undeclared, and choosing it was explicitly forbidden.

**4. Check the prompt has all six parts** (activity plan Part II): scope, inputs as exact
paths, method, output contract, forbidden clauses, stop condition. **A prompt missing the
forbidden clauses is the one that goes wrong.**

**5. Confirm no decision is required.** If the task needs a threshold, estimand, frame, unit,
method substitution, or a judgement that a result is good enough, write the options to
`OPEN_QUESTIONS.md` with the evidence for each and stop.
