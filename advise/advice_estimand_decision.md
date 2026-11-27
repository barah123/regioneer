# Advice on the estimand decision

Take the direction — resolvability primary, calibration slope declared now, method contrast
as a powered secondary. Reasons 1 and 4 are sufficient on their own.

But do not accept that the contribution risk is retired. The evidence cited for retiring it
measures a different thing, and the study as currently scoped may not test the real question
at all. That is worth a week before you commit to a block target.

---

## 1. The retired risk is not retired

The stated kill criterion was: *calibrated probability of resolution is no better than the
raw collision indicator **on held-out panels***. The evidence offered against it is that on
deposited data a naive indicator explains R² = 0.23 of between-block variance while the
properly weighted quantity explains 0.96.

Those are not the same comparison. Both of those quantities are **measured on sequences you
have**. The ambiguity ceiling at R² = 0.96 is not a prediction — it is close to a
deterministic function of the observed data whose accuracy it explains, which is precisely
the finding that motivated the reframing. Computing it well rather than badly moves R² from
0.23 to 0.96. That is a statement about weighting, not about inference.

The open problem is the other one: **a target with 3 sequenced genomes against a neighbour
with 500.** There, the ceiling cannot be computed, because the haplotypes that would collide
have not been observed. It must be *estimated*, with an interval, from a biased sample of
diversity. Nothing in the 0.96 figure speaks to that, and it cannot, because gLM ran at 92%
exact overlap — the regime where observed diversity is nearly complete and extrapolation is
unnecessary.

So the position is: the *measurement* works beautifully; the *inference* is untested.

## 2. And the proposed design may not test it either

This is the part that worries me. Curating for haplotype diversity and adequate reference
support selects blocks where diversity is well sampled — which is exactly where the ceiling
is directly computable and no calibration is needed. Run as scoped, the study could validate
a calculator on the cases that do not require one, and ship a tool whose headline claim
("calibrated resolvability under reference incompleteness") was never evaluated in the
incomplete regime.

**The fix is a within-block resampling design, and it is runnable today on the 20 blocks you
already have.** For each block: subsample the reference to depths of 2, 3, 5, 10, 20 genomes
per species; from each reduced reference predict the ceiling; compare against the ceiling
computed from the full reference. That gives you, with no new curation:

- whether incompleteness-aware prediction beats the naive "no collision observed, therefore
  none exists" indicator — the actual kill criterion, tested properly;
- a calibration curve for the predicted ceiling against the realised one, at known
  incompleteness;
- the depth below which the tool should abstain, which is §15's threshold and currently has
  no empirical basis;
- the within-block ICC, measured rather than assumed.

If that fails, you have learned it for the cost of a week rather than a year of curation, and
the honest deliverable becomes a well-weighted calculator with an explicit coverage warning —
which is still publishable as a resource, just not as a statistical contribution. If it
succeeds, the result *is* the paper's core figure, and curation is then scoped to confirm it.

I would run this before fixing any block target.

## 3. Sizing corrections

**The ±1.21 pp secondary assumes the two frames are the same size. They are not.** The method
contrast runs on the diversity-eligible frame; resolvability runs on the full frame including
low-haplotype blocks. In gLM, 14 of 20 blocks supported exact-disjoint folds and 9 of 20 at
99% identity:

| eligible share of 72 full-frame blocks | eligible n | method-contrast half-width |
| ---: | ---: | ---: |
| 100% | 72 | ±1.19 pp |
| 85% | 61 | ±1.29 pp |
| 70% (gLM exact-disjoint rate) | 50 | ±1.43 pp |
| 45% (gLM 99%-identity rate) | 32 | ±1.79 pp |

The "free secondary" argument survives — ±1.43 for 33 fewer blocks is still a good trade on a
question answered three times — but quote the number you will actually get, and curate the
eligible frame deliberately rather than hoping it falls out.

**State m and ρ.** 72 is a design-effect number and I cannot tell whether ρ was measured in
Step 1c or assumed. It decides everything, and the leverage is entirely in ρ rather than in
how many assays or depths you stack per block, because clustering caps effective sample size
at N/ρ:

| sub-observations per block (N = 72) | ρ=0.3 | ρ=0.4 | ρ=0.5 | ρ=0.6 |
| ---: | ---: | ---: | ---: | ---: |
| 4 | 152 | 131 | 115 | 103 |
| 16 | 209 | 165 | 136 | 115 |
| asymptote (k → ∞) | 240 | 180 | 144 | 120 |

Minimum blocks for ESS = 100 **however many sub-observations you add**: 30 at ρ = 0.3, 40 at
0.4, 50 at 0.5, 60 at 0.6. So if the measured ICC is near 0.3–0.4, the requirement is 30–40
blocks and sits **inside §7.1's existing 30–60 target**, and the whole adequacy-gate problem
disappears. If it is 0.6, 72 is right and near the floor. Report the measured value — it is
the single number standing between you and a curation plan you already have.

## 4. Fix reason 2 before anyone external reads it

"Method identity explains 0.30% of variance; the ceiling explains 96%" is rhetorically strong
and statistically weak. The method estimand is a **paired within-block difference**; a small
share of total variance is exactly what pairing exists to handle, and a consistent 0.5 pp
effect can be real while explaining almost no variance across heterogeneous blocks. A
reviewer will say so.

The defensible arguments are reason 1 (three independent evaluations, no interval excluding
zero in the encoder's favour) and reason 4 (no remaining open content). Both are strong. Lead
with them and demote the variance share to descriptive colour.

## 5. What I would commit to now

1. **Resolvability primary, calibration slope as the target, flexible curve explicitly a
   stretch goal.** Agreed, and declaring it now is right — the drift from slope to curve is
   exactly how a 72-block study becomes a 144-block study.
2. **Method contrast as a declared, powered secondary**, quoted at the eligible-frame
   precision rather than the full-frame one.
3. **The adequacy threshold, written down now.** Agreed it should be set while it is cheap.
   Set it against the measured ICC rather than against 72: "if the eligible frame falls below
   the ESS = 100 floor for the measured ρ, report a calibrated case series under §7.1."
4. **Do not fix the block target until the subsampling study in §2 has run.** It is a week, it
   uses data already in hand, it tests the actual contribution, and it returns the ICC that
   sets the target. Fixing 72 before it is fixing a number using an assumption that study
   will measure.

The recommendation you have is right in direction and premature in precision. The missing
week is the one that tells you whether the thing you are curating 72 blocks to demonstrate
can be demonstrated at all.
