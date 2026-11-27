# Appraisal: Protocol 1 v1.0 as the thing to execute

Reading v1.0 as a plan of work, with amendment 1 alongside it. This supersedes parts of my
earlier review of the amendment, which was written without the protocol in hand; corrections
are flagged.

---

## Verdict

The protocol is unusually well defended against the failure modes that sink comparative-methods
papers. §9's two-stage separation of global method development from panel-local deployment,
§11.3's ambiguity ceiling, §11.2's warning that the regret oracle is not a trainable label,
§13's block-first bootstrap, and the §5 refusal to let "region" stand in for "assay" are each
the thing a reviewer would otherwise demand. The gate structure is real.

Two things need attention before execution, and they are not the ones amendment 1 foregrounds:

1. **The amendment proposes to restructure v1.0's primary endpoint on evidence that measured
   only its secondary endpoint.** v1.0 anticipated this exact substitution in writing.
2. **Scope and schedule are not in the same universe**, and the amendment widens the gap.

Most of the rest of the amendment is a re-ranking of material already present in v1.0, which
is good news — it means the amendment can be shorter, less contentious, and mostly
cross-references.

---

## 1. The endpoint mismatch

v1.0 §11.1 defines the primary utility U as **end-to-end** species-balanced binary accuracy,
with unsupported or failed products **counted as incorrect**. The same paragraph then says:

> Conditional sequence classification among successfully observed inserts is a secondary
> endpoint; do not let it replace the end-to-end result.

The gLM benchmark modelled no primers, no amplification and no read layout. It therefore
measured conditional sequence classification — v1.0's designated secondary endpoint — on
31–107 nt spans, which are not assays under §5's definition at all. The amendment then uses
that result to close H3, demote §10.2, reorder §11, and respecify §14.

This is not a reason to ignore the gLM result. It is a reason to bound what it licenses:

- **It licenses** the §10.2 demotion *as a research-investment decision*, because the
  random-projection control (256 dims, 96.2%, above all four learned models) is strong
  evidence that the learned space does no representational work, and that argument is
  endpoint-independent.
- **It does not license** a claim about U, because U includes the amplification and
  read-feasibility terms that gLM set to zero by construction.

H4 sharpens this. The amendment lists H4 as merely "untouched". But H4 — amplification
constraints can change the preferred assay — is precisely the mechanism by which end-to-end U
diverges from conditional accuracy. H4 being open is not a gap beside the gLM result; it is
the reason the gLM result cannot be transported to the primary endpoint. If H4 is true, a
method's conditional discrimination may not even determine its U-ranking.

**Edit:** wherever the amendment says the gLM study answered something about regioneer's
endpoint, qualify to "conditional-endpoint, sequence-only, sub-assay-length". Keep the
investment decision; drop the endpoint claim.

## 2. Most of the amendment is already in v1.0

Mapping each proposal to the clause that already contains it:

| Amendment proposal | Already in v1.0 as |
| --- | --- |
| Sequence-disjoint regime as primary | §9.3 strict sequence-novelty challenge set, with overlap counts and shared hashes already **required** reporting |
| Resolvability/abstention as primary | §3 secondary Q1 ("how often is ambiguity unavoidable") and Q5 (abstention policy); §5 *Unresolvable*; §11.3; §15 flag set |
| Report regret with hit rate | §11.4 top-k hit rate with tie handling, already listed beside §11.2 regret |
| Random-projection-style cheap control | §10.1's instruction not to compare a tuned model only against GC content, and B4 |
| Exact-match leakage diagnostic | **B2 is exactly this** — mandatory baseline, not a new requirement |
| Haplotype-diversity curation | §7.2 eligibility, though stated in isolate groups rather than haplotypes (see §4 below) |
| Gate 6 | §9.3's existing reporting requirement, promoted to blocking |

**Correction to my earlier review:** I suggested adding a mandatory exact-match classifier
score alongside headline accuracy. That is B2 in §10.1 and already mandatory. The useful edit
is not to add it but to require B2's score to be **printed adjacent to every headline
accuracy** as the leakage diagnostic, rather than buried in a baselines table.

The consequence is that amendment 1 should be rewritten as a re-ranking document: for each
item, "promote §X from secondary to primary, because the gLM pilot shows Y." That is a much
easier thing to get agreed than the current framing, which reads as a repudiation of a
protocol that in fact anticipated almost all of it. §1 of the amendment says as much, then
the body argues otherwise.

The genuinely new content is exactly two things: an external estimate of block-level SD, and
the proposal to drop the learned arm. Those are the only items that need real debate.

## 3. §11.3's ceiling does not bound §11.1's U — demonstrated

The amendment flags this and is right. On v1.0's own formulas: A_ceiling in §11.3 is a
**whole-population** quantity over weights w(s,y), while U in §11.1 is a **nested mean**
(copies within genome, genomes equally within species, 0.5/0.5 target/neighbour) evaluated
per fold and averaged. Minimal counterexample, two folds:

- fold 1: target sequence `a`, neighbour sequence `b`
- fold 2: target sequence `c`, neighbour sequence `a`

Within each fold nothing collides, so each fold's ceiling is 1.00 and an attainable U is
1.00. Pooled, `a` is shared between target and neighbour, so A_ceiling = 0.75. The ceiling
sits **below** a legitimately attainable accuracy. Pooling manufactures collisions that exist
in no evaluation fold. This is the mechanism behind the 3-of-66 cells gLM observed.

**Edit to §11.3:** compute A_ceiling per evaluation fold using that fold's weights, then
aggregate by the identical nested-mean scheme used for U. State explicitly that the
whole-population ceiling is a separate descriptive quantity about the reference library and
bounds nothing. This is a two-line change with no cost, and it protects the endpoint the
amendment wants to make primary.

## 4. §7.2 eligibility is specified in the wrong unit

§7.2 asks for "at least 5 distinct genome/isolate groups per species, preferably 10 or more."
With 92% exact-amplicon overlap, isolate-group count and distinct-haplotype count are very
different quantities, and it is the second that determines whether a block can support a
sequence-disjoint split at all — gLM found only 14 of 20 blocks could, and 9 of 20 at 99%
identity, because the rest had ≤4 distinct target haplotypes.

The amendment puts this in §14 (precision planning). It belongs in **§7.2 (eligibility)**,
as a second criterion alongside the isolate-group count: *distinct observed-amplicon
haplotypes per species, at the evaluated assay*. Note that this is assay-dependent — a block
may be eligible at V1–V3 and ineligible at V4 — which §7.2's current single-number
formulation cannot express.

**Watch the interaction with §7.1.** §7.1 requires including "easy, intermediate, and
intrinsically ambiguous panels" and says not to exclude hard panels because methods perform
poorly. A haplotype-diversity eligibility rule excludes low-haplotype blocks — which are
precisely the intrinsically ambiguous ones, and precisely the evidence the resolvability
endpoint needs. These two rules conflict directly. Resolve by declaring two frames: a
diversity-eligible frame for the method-contrast endpoint, and the full frame (including
ineligible blocks) for the resolvability and abstention endpoint. Low-haplotype blocks are
not failures of curation; they are results.

## 5. §14 needs less amendment than claimed, and a different grid

v1.0 §14 already says no fixed sample size is defensible before surveying blocks, and
prescribes a development-only pilot to estimate block-level paired variability. The amendment
performs that procedure with external data. It is executing §14, not correcting it.

What does need changing is the illustrative grid. "10, 20, 40, 60" is adequate under
isolate-grouped evaluation and not under sequence-disjoint. Using gLM's SD of 5.16 pp:
~105 blocks for ±1 pp (t-based; the amendment's 102 is the z version). But SD is estimated
from 14 blocks, so its own 95% interval is [3.74, 8.31] pp, and since n scales as SD² the
requirement spans ~55 to ~270 blocks. Plan against the upper limit or state the arm is
powered for ±2 pp.

Three further points:

- **The amendment's own summary table misstates v1.0.** It lists the v1.0 block target as
  "10–60". §14's 10/20/40/60 are counts to *examine in a precision simulation*; the curation
  target is §7.1's "approximately 30–60 non-overlapping taxonomic blocks". Fix before
  circulating, or the amendment looks like it is arguing with a document it misread.
- **The SD comes from a selected subsample.** The 14 blocks are those that *could* support
  exact-disjoint folds, i.e. the more haplotype-diverse ones — which under §4 above is also
  the frame you intend to curate for. The direction of bias is not obvious; it is an argument
  for the conservative number.
- **The grid answers the wrong estimand if §11 is reordered.** §14's n is for a between-method
  contrast. If resolvability becomes primary, the planning quantity is a block-level
  proportion: ~97 blocks for ±10 pp, ~385 for ±5 pp at the worst case. Recompute for whichever
  endpoint actually ends up primary.

## 6. The real risk is scope, and no gate catches it

As written, v1.0 commits to: a four-way taxonomy crosswalk with versioned synonym handling
(§6.3); dual extraction methods with boundary auditing (§6.4); 30–60 curated blocks (§7.1);
validated in-silico PCR across a primer table with degeneracy and 3'-end policies (§8.2);
seven mandatory classical baselines including a Qscore replication (§10.1); two to four
learned encoders with full revision provenance (§10.2); a simulation stress grid over quality
profiles × layouts × abundances × community structures × primer scenarios × seeds (§12.1); a
DADA2-based read-processing validation (§12.2); three empirical tiers ending in wet-lab work
with blinding, randomisation and controls (§12.3); a CLI with twelve unit-test classes plus
calibration (§15); and ten figure classes (§17).

§16 budgets 13–16 weeks. That is not a schedule for this scope; it is a schedule for perhaps
the first third of it. Amendment 1 then raises the block target by an order of magnitude and
adds a co-primary evaluation regime.

Gates 1–5 all check *validity*, not *scope*. Nothing in the protocol forces the decision
"this is now too big, cut X." That is the omission most likely to hurt you, because the
failure mode is not a wrong result — it is twelve months of curation with no locked-test
result at the end.

**Suggested addition — a de-scoping ladder, declared now, in priority order.** Everything in
tier 3 is a second paper:

- **Tier 1, the defensible core.** Blocks curated under the corrected §7.2; Track R regions
  *and* Track A assays for a small primer set (V4, V3–V4, V1–V3, full-length); baselines
  B0–B5; both evaluation regimes; U, resolvability, regret and hit rate; error-free plus one
  error profile. This alone is a complete paper, and it is the paper the gLM result points to.
- **Tier 2, add if time allows.** B6 Qscore comparison; one frozen encoder as reference arm;
  the wider simulation grid; Tier 1/Tier 2 empirical data.
- **Tier 3, defer explicitly.** Prospective wet-lab validation (§12.3 Tier 3); the Shiny
  interface; additional encoders; the full factorial stress grid.

Write the ladder into §16 with the condition that triggers each descent — a date, not a
feeling.

## 7. On dropping the learned arm

I would not drop it to zero, for a reason that is about the paper rather than the science.
The contribution stated in §6 of the amendment — "a leakage-resistant benchmark that
establishes when 16S cannot resolve, plus the evidence for not using a language model" —
requires evidence generated *in this study's endpoint*. Citing gLM supplies evidence in a
different endpoint at sub-assay length. One frozen encoder, run as a reference arm under the
same splits, converts a citation into a result and costs one line in a table.

§18's dependency argument is still satisfiable: keep the shipped package pure-classical and
the encoder arm in the analysis repository only. The release and the research arm do not have
to be settled together, and §15 already separates the CLI from optional components.

## 8. What I would do in the next fortnight

1. **Run the §7.1 pilot (2–4 groups) at assay length**, not region length, with Track A
   amplicons through §8.2's in-silico PCR. This single pilot simultaneously: tests whether the
   gLM equivalence transports to 253–460 nt, supplies the block-level SD for §14 in the right
   units and on the right endpoint, and exercises the PCR/feasibility code that H4 depends on.
   Amendment decision 5 is not an optional extra — it is the pilot §14 already requires, run
   at the correct unit.
2. **Before that, a two-hour check**: count distinct observed-amplicon haplotypes per species,
   and exact k-mer-profile collisions at k = 4, 6, 8, as a function of span length across the
   blocks you already have. This tells you directly whether the classical baseline is near
   the information ceiling at amplicon length — the question amendment §5 raises and answers
   by assumption. It also calibrates the §7.2 eligibility threshold empirically rather than
   by analogy to gLM's 20 blocks.
3. **Make the §11.3 fold-matching edit** and the §7.2 unit change. Both are small, both are
   unambiguous improvements, neither requires the H3 debate to be settled.
4. **Rewrite amendment 1 as a re-ranking memo** against the mapping in §2 above, with the H3
   disposition restated as deprioritised-on-cost rather than answered, resting on the
   random-projection control.
5. **Write the de-scoping ladder into §16** before curation starts.

Decisions 1 and 3 of the amendment can be taken now. Decision 4 should wait for step 1.
Decision 2 should be recomputed against whichever endpoint §11 ends up making primary.
