# Review: the proposed critical path

The ordering is right and the priorities are right. Three structural problems and five
smaller gaps. The first problem is the important one, and fixing it moves your gating
decision forward by weeks.

---

## 1. Step 0 and Step 3 are circular — and Step 1 can break the cycle

Step 0 says the estimand decision "can't be deferred past curation because it sets how many
blocks you build." Step 3 says the pilot "produces the SD in the right units on the right
endpoint, which is what finally settles Step 0's block target." Step 0 is therefore gated on
Step 3 while being declared undeferrable and listed first.

Two different decisions are conflated:

- **0a — which estimand is primary.** A scientific and strategic choice. Does not need the SD.
  Can be made today.
- **0b — how many blocks that estimand requires.** Needs a variance estimate.

Only 0b is gated, and **it is gated on Step 1, not Step 3** — see §2. Split them, take 0a now,
and Step 0 stops blocking curation planning.

## 2. Your 56 and 112 are right, but they rest on two undeclared parameters

I reconstructed them: they are a design-effect calculation,
ESS = N·m / (1 + (m−1)ρ), at **m = 4 candidate assays per panel and ICC ρ = 0.4**, against
targets of ~100 effective observations for a calibration slope and ~200 for a flexible
calibration curve. blocks_for(100, m=4, ρ=0.4) = 56; blocks_for(200, m=4, ρ=0.4) = 111.

That logic is correct and it is the right logic — the resolvability endpoint's observation is
a **(panel × candidate assay)** pair, not one number per block, which is exactly why it is
cheaper than the method contrast. But m and ρ are doing all the work and neither is declared:

| target ESS | assays/panel | ρ = 0.2 | ρ = 0.4 | ρ = 0.6 |
| ---: | ---: | ---: | ---: | ---: |
| 100 (calibration slope) | 4 | 40 | **56** | 70 |
| 100 | 6 | 34 | 50 | 67 |
| 100 | 8 | 31 | 48 | 65 |
| 200 (flexible curve) | 4 | 80 | **111** | 140 |
| 200 | 6 | 67 | 100 | 134 |
| 200 | 8 | 61 | 95 | 130 |

At m = 8, ρ = 0.2 you need 31 blocks for a calibration slope and 61 for a flexible curve —
**inside §7.1's existing 30–60 target.** At m = 4, ρ = 0.6 you need 70 and 140. The difference
between "this fits the curation plan we already have" and "this doubles it" is entirely in two
numbers nobody has estimated.

Both are measurable in Step 1, at no extra cost:

- **m** is a design choice you control — how many Track A assays enter each panel. Declaring
  m = 6–8 rather than 4 is free and buys roughly a third of the requirement back.
- **ρ** is estimable directly from the Step 1 output. Step 1 already computes
  target–neighbour collisions per panel per span; that is a resolution outcome per
  (panel × span). With three or more spans you get the within-panel correlation across
  candidate assays empirically.

**So add ρ estimation to Step 1 and 0b is settled days from now rather than after the pilot.**
This is the single highest-leverage change to the plan.

## 3. The decisive regression has dropped out

The check that settles whether the resolvability reframing is correct at all — regress
per-block accuracy on the fraction of target genomes sharing an observed sequence with any
declared neighbour, and compare variance explained against method identity — is not in the
plan. Step 1 is the span-length check, which is a different question: it measures *headroom*,
not whether collisions dominate accuracy.

It runs on existing gLM outputs at the original span (you have accuracy there; you will not
have accuracy at 460 nt without running models). Fold it into Step 1 as a third output
alongside the haplotype counts and the ICC. It is one regression and it is what forces 0a.

## 4. Step 1's claimed fourth answer is overstated, and cheaply fixable

"Does gLM's equivalence plausibly transfer to the unit regioneer actually uses" — the
re-slice computes haplotypes, collisions and the ceiling. Those bound what *any* method can
do; they do not tell you whether the k-mer/encoder equivalence holds at 460 nt. Transfer is a
statement about method performance and needs methods run.

The fix is cheap: you have the re-sliced sequences and the checkpoints. Add B4 (k-mer, k =
4/6/8) plus one encoder at the amplicon spans. No new code, a few hours of compute, and it
answers amendment §5's question directly instead of by inference. It remains the conditional
endpoint — no PCR — but that is precisely the comparison gLM made, so it is the like-for-like
test of length transfer.

## 5. "Confirmed outright" is one notch too strong

If shared haplotypes persist at 460 nt, no representation can separate *those pairs*, and the
resolvability framing is confirmed **for the collision-dominated stratum** with the headroom
for protocol 2 bounded. The residual question does not vanish; it moves to the near-collision
regime — pairs differing by one or two positions, where sequencing error rather than sequence
identity decides the outcome. That is where a method difference could still live, and it is
also where your error model has to be specified. Worth saying, because it is the one place the
"it's just a string comparison" argument does not reach.

## 6. Smaller gaps

**Tier 2 data has no step.** It sits in "what I'd flag" as a parallel aside, having been
argued to be the difference between a tool and a proposal. Identifying public mock communities
with usable primer metadata is a database and literature task that runs fully off the critical
path. Make it Step 1b with a name against it; it will not survive as a flag.

**Step 5 conflates two orthogonal axes.** "Both regimes co-primary, resolvability primary" is
not well formed. Evaluation *regime* (isolate-grouped vs sequence-disjoint) and *endpoint*
(resolvability vs method contrast) are independent; you have a 2 × 2. State which cells are
confirmatory and which are descriptive. As written it is the kind of ambiguity that becomes a
reviewer comment.

**Nothing names what Step 5 freezes.** §15's abstention thresholds — target compatibility
≥ 0.95 and a calibrated lower-confidence U ≥ 0.90 — become the *primary decision rule* once
resolvability is primary. They must be frozen with a stated basis before the locked set is
touched. This is the item most likely to be fudged under pressure, because it is the one where
a small adjustment visibly improves the headline.

**No adequacy gate at 4 → 5.** The de-scoping ladder protects Step 4's *duration*. Nothing
states the criterion for curation having produced enough to proceed. Suggest: fewer than ~20
blocks with both adequate haplotype diversity and adequate reference support → report case
studies under §7.1's own instruction, do not attempt a population claim.

**Software is not Step 6.** §15's CLI is how Steps 3–5 are *run* — `assays extract`,
`benchmark run`. If the analysis is written as scripts and packaged afterwards, it gets
rewritten. Build Steps 3–5 inside the package from the start so Step 6 is documentation,
fixtures and release, not development.

---

## Revised ordering

1. **0a — choose the primary estimand.** Today. No new data needed.
2. **Step 1, extended.** Re-slice at amplicon coordinates; per span report haplotypes per
   species, target–neighbour collisions, fold-matched ceiling; **plus** the collision-vs-method
   regression on existing outputs, **plus** the within-panel ICC, **plus** B4 and one encoder
   at the re-sliced spans. Runs on data already present.
3. **0b — set the block target** from the measured ICC and your declared m. Days away, not
   weeks.
4. **Step 1b, in parallel.** Secure Tier 2 mock-community data.
5. **Step 2 — protocol edits needing no new data**, including the de-scoping ladder and the
   §15 threshold freeze written down.
6. **Step 3 — assay-length pilot.** Now confirms the block target rather than establishing it,
   and its real job is exercising the in-silico PCR path that H4 depends on.
7. **Steps 4–6 as proposed**, with an adequacy gate at 4 → 5 and the package built from Step 3
   onward.

The substantive change is that Step 1 carries four cheap additions and consequently settles
the block target before curation starts, instead of after the pilot.
