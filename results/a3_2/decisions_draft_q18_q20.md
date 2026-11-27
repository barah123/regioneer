# Drafted decision text — Q18, Q19, Q20, and the D21/D44 corrections

`DECISIONS.md` is not agent-editable, so this is text for you to accept, change or reject. The
follows DECISIONS.md, which currently ends at D52. Nothing here has been written into
`DECISIONS.md`.

Every number below is measured and sourced in `results/a3_2_taxonomy_crosswalk.md` §5.

---

## D53 — The family bound on D46's union (resolves Q18)

D46 says an organism is a congener of the target if it is one under either the current or the
prior circumscription. That wording is unbounded, and read systematically it makes *Escherichia
coli* a congener of *Cutibacterium acnes* through the wastebasket basonym *Bacterium*. The bound:

> **A prior genus counts toward D46's union only when the prior genus and the current genus sit
> in the same family under the declared taxonomy of D44.**

Rationale: a genus split within a family is a phylogenetic refinement among organisms that remain
close relatives, which is exactly the case where removing the organism from the panel loses a
true confuser. A reassignment that crosses families is the correction of a historical error, and
the two organisms were never close.

Applied to all three NCBI prior-name classes — `<Synonym>`/`<EquivalentName>`, `<Name>`, and
`<Includes>`. The three give the same answer, so the class scope needs no separate decision.

A prior genus with no prokaryotic genus record, or resolving to a rank other than genus, has no
family and is excluded. Where a name has more than one prokaryotic genus record, no family is
assigned and the claim is excluded; the candidates are recorded rather than chosen between.

**Supersedes the two hand-named pairs in `results/taxonomy_version_checks.md` §4.** The bound
derives both — *Bacteroides*/*Phocaeicola* and *Actinomyces*/*Schaalia* — rather than listing
them.

**Measured effect.** Unit: one target species in one habitat. Frame: the 488 habitat panel labels
at the 0.25 cut, D55's rows excluded.

| scope | adult_gut | infant_gut | oral | skin | vaginal |
| --- | ---: | ---: | ---: | ---: | ---: |
| D46 as measured, two hand-named pairs | 76 | 17 | 138 | 28 | 4 |
| D53, the family bound | 76 | 17 | **140** | 28 | 4 |

Identical membership in four habitats, no losses anywhere. Oral gains *Arachnia propionica* and
*Cutibacterium acnes*, both formerly *Propionibacterium*, both Propionibacteriaceae, each other's
only congener in oral — a true confuser pair the hand list missed.

**The 1980 Approved Lists alternative was computed and is not adopted.** It disagrees with the
family bound in both directions — 88 claims it keeps that the family bound drops, 16 the reverse —
and lands at 84/26/145/28/4, closer to the unbounded reading. The wastebasket genera were
themselves validly published and on the Approved Lists, so a date does not exclude them.

---

## D54 — Congener relations are unioned across declared sources (resolves Q19)

Where D44 declares more than one reference source for a habitat, the congener relation is the
**union** of the relations each source supports, subject to D53's family bound. No source is
chosen over another, and source disagreements need no adjudication.

For oral this means eHOMD v4.2 and NCBI are unioned. The 89 oral labels with no eHOMD mapping
contribute nothing from that source and are covered by NCBI.

**Measured effect: none in this frame.** 13 of the 14 eHOMD/NCBI genus disagreements are
within-family and survive the bound; the fourteenth is on a row with no NCBI family. Oral is 140
with the union and 140 without it. The union is adopted because it cannot remove a confuser, not
because it changes a number here.

---

## D55 — The two genus-level panel rows are excluded, and the oral one is reported (resolves Q20)

`genus:Enterobacter` and `genus:Streptococcus` are genus-level entries in a species column. They
are **excluded at the point of use**, not deleted: `habitat_panels/*.tsv` stays the record of what
the profiler emitted, and both rows remain in `results/taxonomy_crosswalk.tsv` flagged.

Measured effect: none. 76/17/140/28/4 both with and without them. Oral's species-at-cut count
falls 158 → 157.

**The oral row must be reported beside the oral result, not only in the exclusion log.**
`genus:Streptococcus` has oral prevalence 0.547258: more than half of oral samples carry
*Streptococcus* the profiler could not resolve to species, contributing no panel member.
*Streptococcus* is a large genus of closely related oral species, and oral is the habitat that
refuses. The oral neighbour sets therefore likely **under-represent *Streptococcus* specifically**,
and oral's true situation is likely **worse than measured, not better**. This is an INFERENCE from
an observed prevalence, and is to be stated as one.

---

## One line to add to D21

Proposed wording, to append to D21 rather than stand as its own entry:

> D21 governs illustrations as well as numbers. A worked example in a decision must be drawn from
> a retrieved record, cited the same way a number is. An example supplied from recall is the same
> failure as a number supplied from recall, in a less obvious place.

---

## Correction to D44's worked example

D44 currently illustrates the version rule with *Prevotella melaninogenica* → *Segatella*. NCBI
has not made that move: taxid 28132 is still *Prevotella melaninogenica* as retrieved 24 Nov 2026,
and "Segatella melaninogenica" returns no hits. The rule is unaffected; only the illustration is
wrong.

Two replacements, both verified against the retrieved records, either of which carries the same
point:

- ***Prevotella copri* → *Segatella copri*.** Taxid 165179 is *Segatella copri* and carries
  `Synonym: Prevotella copri Hayashi et al. 2007`. Same genus move, same family (Prevotellaceae),
  and it is a real record. It has the additional merit of being one of the 41 labels that forward
  name search cannot reach, so it illustrates the retrieval asymmetry at the same time.
- ***Bacteroides vulgatus* → *Phocaeicola vulgatus*.** Taxid 821, carrying
  `Synonym: Bacteroides vulgatus Eggerth and Gagnon 1933 (Approved Lists 1980)`. This is the pair
  D46 was written for, so it illustrates the rule and its motivating case together.

Recommendation: use *Phocaeicola vulgatus*, since it is the case D46 exists to handle.
