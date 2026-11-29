# There is no universal answer, and here is how to get yours

**Draft status:** Abstract and Introduction only. Results/Methods/Discussion follow
`02_PAPER_PLAN.md` section by section. The Q29 sensitivity sweep (§Methods, below) was still
running at the time this installment was written; its result is reported as pending, not
assumed, until the background computation finishes and is checked.

---

## Abstract

Published advice on which region of the 16S rRNA gene to sequence disagrees across studies, and
the disagreement is usually attributed to differences between the studies rather than to a
property of the recommendation itself. We tested this directly on one consistent set of 265
target-neighbour panels (234 distinct target species) spanning five body-site habitats (adult gut, infant gut, oral, skin,
vaginal), using one engine, three verified assays (V3–V4; V4 with two independently verified
primer-pairing provenances), and two independently built reference sources (complete bacterial
genomes; standalone 16S deposits). Whether two organisms can be told apart changed with the
habitat (resolvability profiles differed materially across all five sites), with which
reference database was consulted (four vaginal *Lactobacillus* panels were resolvable under one
reference source and only insufficient-evidence under the other, reproducing identically across
all three assays), with which assay variant was run (three skin *Staphylococcus* panels showed
a narrow, tolerance-crossing disagreement between reference sources under one assay and a
decisive cross-source agreement under another), and with which taxonomy version defined genus
membership (identical reference counts gave 5.8% versus 8.0% oral panel coverage depending on
which of two taxonomies set congener boundaries). A fifth, independent axis — how much reference
depth a given taxon needs before an answer can be trusted — varied 25-fold across four measured
taxa and tracked the rarity of the organism's specific look-alike sequences rather than how well
studied the organism is (r = −0.19 against a sampling-effort proxy). We built a tool,
`regioneer`, that computes the resolvability answer directly from a declared target, a declared
neighbour set, and a declared assay, returning `resolvable`, `not_resolvable`, or
`insufficient_evidence` with a stated reason rather than defaulting to a guess. The tool refuses
openly where the companion methods paper (Paper 1, cited once) argues the underlying matching
procedure should stay a careful lookup rather than a learned model. These findings do not show
that any published region recommendation is wrong; they show that a region recommendation is a
statement about a declared organism set and a declared reference source, and does not transfer
to a different one without being recomputed.

## Introduction

Studies recommending a particular 16S rRNA region for bacterial identification routinely
disagree with each other. One study recommends V1–V3 for plant-associated genera; another finds
V1–V2 best resolving for respiratory pathogens; a third finds V4 optimal for vaginal species. The
standard reading of this literature treats each recommendation as correct for its own study and
leaves open why a different study, asking what looks like the same methodological question,
would arrive somewhere else. We argue the disagreement is not a methodological failure of any
individual study. It is what the underlying task does: whether a target organism can be
distinguished from a candidate confuser depends on whether the two happen to share an identical
sequence in the region being read, and which organisms are the relevant confusers is set by
where the identification is being done, which reference collection is consulted to establish
depth and composition, which primer pair is actually run in the laboratory, and which taxonomic
circumscription decides who counts as a close relative in the first place. A region
recommendation is therefore a function of four declared inputs — habitat, reference source,
assay, taxonomy version — not a property of the region alone, and changing any one of the four
can change the answer for the same target organism.

This paper tests that claim directly rather than arguing it from the three disagreeing studies
alone. We built a reference engine that computes, from a declared target species and a declared
neighbour set, whether the two can be told apart by a declared assay against a declared reference
source — and that refuses, with a stated reason, when the reference data available cannot
support an answer at the project's declared tolerance. We then ran the same 265 target-neighbour
panels (234 distinct target species) spanning five habitats, against two independently constructed reference sources and
three independently verified assay rows, and measured where the answer changed. We did not
select for disagreement: the panels, reference sources, and assays were each built and verified
before any cross-comparison was run, following the same discipline — verify the primary source,
record the verification, never infer a pairing a paper does not state — used throughout.

The engine's own refusal behaviour is deliberately conservative, and that choice is argued for,
not merely declared, in a companion methods paper (cited here once, in a single sentence): a
benchmark of frozen genomic language models against simple k-mer counting on the same
fine-scale bacterial-identification task found the two statistically equivalent on a standard
evaluation design, found that design's apparent equivalence partly an artifact of 92% exact
sequence overlap between training and test data, and found a scrambled, biologically
meaningless projection of k-mer features outperforming every tested language model outright.
That paper's conclusion — that a careful lookup over verified reference sequences is not a
weaker substitute for a learned model on this task, but the more defensible choice — is why this
tool is built the way it is: as a declared computation over a declared, verified reference
store, rather than a model that reports a score without saying what reference evidence, if any,
produced it.

Section 2 describes the engine and the reference sources it computes over. Section 3 reports the
four-axis disagreement — habitat, reference database, assay, taxonomy — on the same 265 panels.
Section 4 reports the reference-depth-transport finding (the 25-fold result) and the
oral-habitat coverage floor. Section 5 states what the tool refuses to claim, and why.
