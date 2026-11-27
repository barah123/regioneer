---
description: Run the four standing checks (D11, D47) against a result before reporting it
---

Run the four standing checks against the result just produced. Report each as pass or fail
with the evidence, and do not report the result itself until all four pass.

**1. Unit check (D11.1).** Does every reported quantity state its unit of analysis, and does
that unit match the unit of the decision it informs? This project's recurring failure is a
pooled quantity used to bound a per-fold one, a per-species number used for a per-panel claim,
or isolate groups used where haplotypes are operative.

**2. Leakage check (D11.2).** Is every accuracy reported beside B2's exact-match score?

**3. Frame check (D11.3).** Does every count state which frame it was computed on?
`gLM-screened` is an explicit frame name and a number carrying it may never be quoted as a
general rate (D19).

**4. Version check (D47).** Does every quantity state its taxonomy version, and do any two
quantities about the same organism come from different versions? The prevalence source
(MetaPhlAn via curatedMetagenomicData 3.20.0) and the reference source (NCBI, eHOMD v4.2 for
oral) have independent versions — see D44 and D45.

Then confirm D21: every number informing a decision is written to `results/` with its inputs,
method and retrieval date **in this session**, and logged in `STAGE_LOG.md`. A number that
exists only in conversation does not exist.
