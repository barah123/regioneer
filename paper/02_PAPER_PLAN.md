# Paper 2 plan: "there is no universal answer, and here is how to get yours"

**Status:** plan, not a draft. Every claim below is mapped to evidence already computed and
checked in this project. **Date:** 27 November 2026.

**Companion document:** `../gLM/Regioneer_Research_Protocol_Package/paper/00_PAPER_PLAN.md` is
Paper 1 ("the way this gets tested is broken, and the clever methods aren't winning") — the
gLM-evidence methods paper. That document predates this one and is scoped to a single organism
set, explicitly disclaiming a cross-habitat demonstration. This paper is the cross-habitat
demonstration. The two connect by one citation: this paper states in a sentence that a tool
like this has to be a careful lookup rather than a learned model, citing Paper 1, and then gets
on with its own, larger argument.

---

## The claim

Published advice on which 16S region to sequence cannot be trusted as written, not because any
paper got it wrong, but because the answer genuinely differs by body site, by which reference
database is consulted, by which variant of an assay is run, and by which taxonomy version
defines "the same organism." This project measured all four kinds of disagreement on the same
265 D53 panels (234 distinct target species), in one framework, and built the tool that computes the answer instead of
guessing it — or refuses, with a stated reason, when the reference data cannot support an
answer at all.

---

## What this paper is and is not

**It is** a direct, cross-habitat demonstration that region/reference/assay/taxonomy choice
changes the answer for the same organisms, plus the tool that replaces guessing with a
computed, falsifiable answer (resolvable / not resolvable / insufficient evidence, never a
silent default).

**It is not** a benchmark of language models or a claim about which method understands DNA.
That is Paper 1's territory, cited once, in one sentence, for why this tool is deliberately a
careful lookup rather than a learned model.

**Framing already fixed before this session**, in `STAGE1_FINDINGS.md` §7: *"Published region
recommendations do not transport across habitats. The mechanism is that resolvability is
collision-dominated and the neighbour set is habitat-determined... Do not lead with the
amplicon finding. It is published... and appears here as a replication inside a methodological
contribution."* Everything below fleshes out that pre-declared claim with direct measurement;
it is not a new pivot.

---

## Structure, with evidence per section

### 1. It differs by body site

**Unit: one (panel, assay) pair. Frame: 265 D53 panels × 3 assays, `analysis_tier =
"deposits_16s"`** (the declared primary tier — see §2).

| habitat | V3-V4 | V4 (515F+806R) | V4 (515F+806RB) |
| --- | --- | --- | --- |
| adult_gut | 11 resolvable / 5 not_resolvable | 8 / 8 | 8 / 8 |
| infant_gut | 12 / 1 | 10 / 3 | 10 / 3 |
| oral | 4 / 3 | 4 / 3 | 4 / 3 |
| skin | 5 / 11 | 3 / 13 | 3 / 13 |
| vaginal | 0 / 0 (4 insufficient_evidence) | same | same |

Source: `results/a3_1/tier_comparison.md`, §"The primary-tier headline"; raw rows in
`results/a3_1/five_habitat_run_deposits.tsv`. The same 265 panels (234 distinct target
species), run under one engine, give materially different resolvability profiles by habitat
alone. (The "20" figure belongs to the gLM predecessor study's development-block count, a
different frame entirely - caught and corrected 28 November 2026 after appearing in an earlier
draft of this plan.)

### 2. It differs by which reference database is consulted

**The declared rule (project lead, 26 November 2026): `deposits_16s` is primary; complete
genomes is reported beside it as a sensitivity, never averaged or chosen between per panel.**
Resolved on a structural fact, not a preference: deposits_16s is the only tier applicable in
all five habitats (D61); complete genomes is barred in adult_gut and oral (D43). A combined
common-scale rule was proposed and explicitly deferred to Tier 2, since it assumes the two
sources sample the same diversity — unchecked.

**The worked case.** All four vaginal *Lactobacillus* panels (*crispatus*, *gasseri*, *iners*,
*jensenii*) flip direction depending on which database is consulted: `resolvable` under
complete genomes (min depth 9, cleared by *L. jensenii*) to `insufficient_evidence` under
deposits (min depth 3, driven by *L. iners*'s 3-deposit floor against congeners' 30-479). This
reproduces **identically across all three assays** — it is a property of the two reference
sources and the habitat, not of the primer pair used to query them. Source:
`results/a3_1/tier_comparison.md`, §"The worked case"; the underlying depth asymmetry (30
genomes vs. 3 deposits for *iners*, the opposite direction from *jensenii*'s 9 vs. 36) is in
`OPEN_QUESTIONS.md` Q30.

### 3. It differs by which assay variant is run

**806R and 806RB** (Caporaso 2012's original V4 reverse primer vs. Apprill 2015's single-base
revision) are indistinguishable on this dataset — identical verdicts everywhere, in both tiers
— because no D53 panel sequence carries the base the revision was designed to tolerate. That
null is itself reported, not suppressed (`OPEN_QUESTIONS.md` Q31).

**V3-V4 vs. V4 is not null.** Three skin *Staphylococcus* panels (*capitis*, *epidermidis*,
*hominis*) disagree across reference tiers **under V3-V4 only** — a narrow, near-tolerance
disagreement (ceilings ~1.000 vs. ~0.985-0.989, opposite sides of the 0.01 tolerance). Under
**either** V4 assay, the two tiers agree decisively: both report much lower ceilings
(~0.57-0.60) and both call `not_resolvable` outright. V4 is measurably weaker than V3-V4 at
telling these three species apart, and both reference sources agree on that once V4 is the
instrument asked. This is the sharpest case in the data of assay choice changing *which*
question the data can settle, not only the margin on the answer. Source:
`results/a3_1/tier_comparison.md`, §"The Staphylococcus finding."

### 4. It differs by which taxonomy version is in force

**D44:** the same oral panels, built on MetaPhlAn genera vs. eHOMD genera, on **identical
reference counts**, give 5.8% vs. 8.0% coverage at the complete-genome tier. Nothing about the
organisms or the sequencing changed; only which genus boundaries were used to decide who counts
as a confusable neighbour.

**D46, the mechanism:** congener membership is defined as the union over taxonomy versions
*because* a genus split removes a true confuser by nomenclatural act alone — *Phocaeicola
vulgatus* was *Bacteroides vulgatus*, and under current naming alone it no longer shares a
genus with the *Bacteroides* species it is still, biologically, closely related to and
confusable with. Renaming an organism changes which relatives it is compared against, with no
change to the organism itself.

### 5. Required reference depth varies 25-fold, and tracks the wrong-look-alike problem, not fame

**D50.** The depth needed to reach the declared tolerance ranges from 5 (brucella/ochrobactrum)
to 125 (rhizobium/agrobacterium) across four measured taxa — 25-fold. Correlation with how
well-studied the organism is: **r = −0.19**, ruling out the obvious explanation. What it
correlates with instead is median target-side collision frequency: 0.386 at the low end (needs
depth 5), 0.008 at the high end (needs depth 115). The quantity that governs how much data you
need is measurable in advance; how famous the bacterium is, is not it.

### 6. The mouth has the least usable reference data of the five sites examined

Oral's deposits-tier coverage is 14.6% — the lowest of the five habitats measured, and the
habitat where this kind of identification is most often used clinically. Source: D43's measured
ranking, cited directly in `results/a3_1/five_habitat_summary_deposits.md`. oral also carries
106 of 265 panels refused outright at `panels_validate` under deposits_16s (no reference
sequence for a member at all) — the largest refusal count of any habitat, in the tier that
reaches it at all.

### 7. The tool

`resolve()` / `abstain()` / `recommend()` (the `regioneer` R package) take a target organism and
its declared neighbour set and return a verdict — `resolvable`, `not_resolvable`, or
`insufficient_evidence` — with the ceiling, the depth behind it, and a stated reason, never a
silent default or an imputed answer. Every one of sections 1-6 above is this tool's own output,
not a separate calculation; the paper's demonstration and the paper's contribution are the same
object.

---

## What is deliberately left out

- Which method best predicts resolvability from sequence features alone. Not this project's
  question; the tool computes the answer directly from declared references rather than
  predicting it.
- A single combined ceiling across both reference tiers. Deferred to Tier 2 (§2).
- Any claim that this demonstrates non-transport in general, beyond the five habitats and 265
  panels actually run. Five is not "all habitats."

---

## Honest weaknesses to state in the paper

1. Reference depth, taxonomy version, and assay choice were tested on the *same* 265 panels
   across five habitats — not an independently sampled design across many more habitats
   or many more organisms.
2. `deposits_16s` is declared primary on a structural (coverage) argument, not because it is
   known to be the more accurate reference source; D50's point that required depth does not
   track fame applies here too and has not been separately checked for the two reference
   sources' relative reliability.
3. Two open questions remain genuinely open and bound what can be claimed: Q27 (ambiguous-base
   collisions, excluded rather than flagged, in the current store) and whichever of Q28's
   residual follow-on items are still outstanding when this is drafted in full — check
   `OPEN_QUESTIONS.md` for current status before finalizing any number quoted here.
4. The engine itself had two defects found and fixed during this project's own verification
   work (a runner-script truncation that would have silently collapsed a 3-assay run to one
   assay's numbers; a terminal-3′-policy inversion that checked the wrong end of the reverse
   primer). Both are now caught by regression tests and an explicit row-shape assertion, and
   neither affected any number reported above — but their existence argues for stating, in the
   paper itself, that every number was independently re-verified against the output file rather
   than trusted from the generating script's own printed summary, which is this project's
   standing practice and should be named as such.

---

## Figures (draft list, not yet built)

1. The four-way disagreement: same panels, verdict by habitat / by reference tier / by assay /
   by taxonomy version, one figure per axis or a small-multiples panel.
2. The vaginal flip: depth bars for the four *Lactobacillus* species under both tiers, with the
   tolerance line marked.
3. The Staphylococcus case: ceiling by assay × tier for the three species, showing V3-V4's
   narrow cross-tier disagreement collapsing into decisive cross-tier agreement under V4.
4. Required depth vs. collision frequency (D50), log-log, the four measured taxa.
5. Coverage by habitat and reference tier, oral marked as the floor.

---

## Next step

Decide whether `02_PAPER_PLAN.md`'s evidence (D44/D46/D50, the tier comparison, Q27-Q31) is
complete enough to draft prose from, or whether a specific additional habitat/organism pair
should be run first to strengthen §3 or §4 before drafting. Absent that, drafting can start
directly from this plan, section by section, the same way Paper 1's plan preceded its draft.
