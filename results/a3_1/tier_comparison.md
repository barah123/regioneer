# Tier comparison — deposits_16s declared primary, complete_genomes reported as sensitivity

**Written 27 November 2026, closing Q30.** Source files: `results/a3_1/five_habitat_run.tsv`
(complete_genomes, 795 rows = 265 panels × 3 assays) and
`results/a3_1/five_habitat_run_deposits.tsv` (deposits_16s, same shape). Both runs completed
with `n_errored = 0` and passed the row-shape check (265 panels × 3 assays, verified
explicitly, not merely counted).

## The rule, and why it is this one

**Declared by the project lead, 26 November 2026: deposits_16s is primary; complete_genomes is
reported beside it as a sensitivity, never averaged or chosen between per panel.**

This resolves on an input, not an outcome. Under D61/D43, `deposits_16s` is marked applicable in
all five habitats; `complete_genomes` is barred in `adult_gut` and `oral` (R06, R08,
`applicable = no`). deposits_16s is the only tier that can stand as primary across every
habitat this project reports on — a structural fact about which tier has a footprint, not a
preference for the verdicts it happens to produce.

The two tiers' underlying reference pool sizes are not combined. A combined common-scale rule
(deposits + 2.00 × genome-derived, deduplicated by sequence) was proposed as a better long-run
answer, but is explicitly **deferred to Tier 2**: summing assumes the two sources sample the
same diversity, and that assumption has not been checked. Nothing in this document sums the
tiers; each is reported on its own declared frame.

## The primary-tier headline

**Unit: one (panel, assay) pair. Frame: all 265 D53 panels × the 3 assays in `assays.tsv`, under
`analysis_tier = "deposits_16s"`.**

| habitat | assay | insufficient_evidence | not_resolvable | resolvable | refused (panels_validate) |
| --- | --- | ---: | ---: | ---: | ---: |
| adult_gut | V3-V4 (Herlemann 2011) | 38 | 5 | 11 | 22 |
| adult_gut | V4 (515F+806R, Caporaso 2012) | 38 | 8 | 8 | 22 |
| adult_gut | V4 (515F+806RB, +Apprill 2015) | 38 | 8 | 8 | 22 |
| infant_gut | V3-V4 | 4 | 1 | 12 | 0 |
| infant_gut | V4 (806R) | 4 | 3 | 10 | 0 |
| infant_gut | V4 (806RB) | 4 | 3 | 10 | 0 |
| oral | V3-V4 | 27 | 3 | 4 | 106 |
| oral | V4 (806R) | 27 | 3 | 4 | 106 |
| oral | V4 (806RB) | 27 | 3 | 4 | 106 |
| skin | V3-V4 | 12 | 11 | 5 | 0 |
| skin | V4 (806R) | 12 | 13 | 3 | 0 |
| skin | V4 (806RB) | 12 | 13 | 3 | 0 |
| vaginal | V3-V4 | 4 | 0 | 0 | 0 |
| vaginal | V4 (806R) | 4 | 0 | 0 | 0 |
| vaginal | V4 (806RB) | 4 | 0 | 0 | 0 |

**adult_gut and oral carry real verdicts here** — the two habitats `complete_genomes` cannot
reach at all under D43 (every row there is `<NA>` on that tier; see below). This is the primary
tier's whole reason for being declared primary: it is the only one with a footprint in the two
habitats the paper's argument rests on.

**806R and 806RB are indistinguishable in this data, under every habitat, at strict matching
(`max_mismatch = 0`, no terminal-3′ policy).** The two oligos differ at exactly one position
(H→N); nothing in the D53 panels' sequences carries the base (G) that position was widened to
tolerate, so the two assay rows produce identical verdict counts everywhere, in both tiers. This
is a measured null on the 806R/806RB distinction specifically, not evidence that assay choice
is unimportant generally — see the V3-V4-vs-V4 and the Staphylococcus findings below, both of
which show real, substantial assay effects.

## Sensitivity: the same panels under complete_genomes

**Unit and frame as above, `analysis_tier = "complete_genomes"`.** adult_gut and oral are
entirely `<NA>` (228 and 420 panel-assay rows respectively) — D43 bars a verdict there on tier
grounds alone, not reported as a comparison point. Only `infant_gut`, `skin` and `vaginal` carry
a verdict under both tiers and are eligible for direct comparison.

## The cross-tier comparison — where both tiers speak

**Unit: one (panel, assay) pair that reached an `abstain`-stage verdict under BOTH tiers. Frame:
135 of 795 panel-assay rows** (the rest are either tier-inapplicable under complete_genomes, or
refused under one or both tiers for a stated reason unrelated to a verdict comparison).

| | n |
| --- | ---: |
| agree | 96 |
| **disagree** | **39** |

By assay: V3-V4 disagrees on 15 of 45 comparable rows; each V4 variant disagrees on 12 of 45.
**V3-V4 disagrees more often across tiers than either V4 assay does** — itself an assay-choice
finding, not only a tier-choice one.

### The worked case: vaginal flips end-to-end, now shown assay-independent

All four vaginal *Lactobacillus* panels (*crispatus*, *gasseri*, *iners*, *jensenii*) flip in the
same direction under **every one of the 3 assays**: `resolvable` (complete_genomes, min depth 9,
driven by *L. jensenii* clearing D61's gate) to `insufficient_evidence` (deposits_16s, min depth
3, driven by *L. iners*' 3-deposit floor — the asymmetry Q30's original measurement traced to a
10-fold source-specific gap in the opposite direction from *jensenii*). This was first measured
on V3-V4 alone; the two newly-run V4 assays reproduce it identically, which is new information:
the flip is a property of the two reference sources and this habitat, not of which primer pair
is used to query them.

### The Staphylococcus finding: assay choice changes *which* disagreement exists, not just its size

Three skin panels (*Staphylococcus capitis*, *S. epidermidis*, *S. hominis*) disagree across
tiers **under V3-V4 only**:

| species | assay | complete_genomes | deposits_16s |
| --- | --- | --- | --- |
| *S. capitis* | V3-V4 | resolvable, ceiling 1.000 | not_resolvable, ceiling 0.985 |
| *S. capitis* | V4 (806R) | not_resolvable, ceiling 0.591 | not_resolvable, ceiling 0.598 |
| *S. epidermidis* | V3-V4 | resolvable, ceiling 1.000 | not_resolvable, ceiling 0.989 |
| *S. epidermidis* | V4 (806R) | not_resolvable, ceiling 0.575 | not_resolvable, ceiling 0.581 |
| *S. hominis* | V3-V4 | resolvable, ceiling 1.000 | not_resolvable, ceiling 0.987 |
| *S. hominis* | V4 (806R) | not_resolvable, ceiling 0.587 | not_resolvable, ceiling 0.582 |

Under V3-V4, the two tiers nearly agree (ceilings 1.000 vs. ~0.985-0.989) and land on opposite
sides of the 0.01 tolerance — the narrow, genuinely borderline disagreement Q30's original
measurement reported. Under **either** V4 assay, the two tiers agree decisively: both report
substantially lower ceilings (~0.57-0.60) and both call `not_resolvable` outright. V4 is a
markedly weaker assay for telling these three *Staphylococcus* species apart than V3-V4 is, and
both reference sources agree on that once V4 is the instrument asked — a sharper, assay-robust
finding than the tier-disagreement it replaces for this species set, and the clearest case in
this run of assay choice changing the question being asked, not just the margin on the answer.

### The remaining disagreements

The other eleven disagreeing panels (two *Neisseria* and five *Streptococcus* species on skin,
one *Streptococcus* in infant_gut) reproduce identically across all three assays — same
direction, same depths, same reason — consistent with these being depth/reference-availability
disagreements rather than primer-specific ones.

## What this is not

This document does not choose a verdict for any panel where the two tiers disagree. Both
verdicts are reported, with the primary/sensitivity labelling stating which is declared
authoritative and why, exactly as D62's standing-sensitivity precedent requires. No panel's
"true" status is asserted where the tiers disagree; the disagreement itself is the reported
finding (Q30).
