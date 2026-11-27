# A4 — candidate survey sources for the six declared habitats

**Date:** 23 November 2026. **Status: a proposal for the project lead to approve or reject.**
Nothing has been fetched. D34 settles the membership rule (detection prevalence ≥ 25%, union
across declared surveys); it does not authorise collection, and the sources must be named
before collection rather than chosen afterwards.

**Verification.** Every row below was checked by web search on 23 November 2026, not recalled.
Where a DOI appeared directly in the search result it is marked **confirmed**. Where the
journal, volume and pages were confirmed but the DOI string was not returned, the DOI is
marked *unconfirmed* and must be checked before it enters any document.

---

## The distinction that governs this list

D34 requires **detection prevalence**: the fraction of samples in which a species is detected.
That needs **per-sample** data, not a published species list. Most papers report summary
tables only. A source is usable for D34 only if per-sample species calls can be obtained.

This rules out one otherwise obvious candidate. **eHOMD is a reference database, not a
prevalence survey** — it records which species occur in the oral cavity, not how often they
are detected. It is valuable for the candidate species universe and for taxonomy, and it
cannot supply a prevalence.

---

## 1. The strongest single candidate, spanning four of the six habitats

**curatedMetagenomicData** — Pasolli et al. 2017, *Nature Methods* 14(11):1023–1024.
DOI 10.1038/nmeth.4468 (**confirmed**). Bioconductor package, actively maintained.

Uniformly processed species-level abundance tables across HMP body sites and 25+ further
studies, all profiled with the same pipeline (MetaPhlAn3), with standardised per-participant
metadata.

**Why this matters more than any individual paper.** D34 requires one prevalence definition
applied consistently, and `habitats_load()` warns when definitions are mixed. Computing
prevalence from several papers' own summary tables guarantees mixed definitions. Computing it
from one uniformly processed resource does not. It covers **adult gut, oral, skin and
vaginal**.

Its limits: it is metagenomic, so it inherits MetaPhlAn's detection floor as the effective
definition of "detected", and that floor becomes part of D34's prevalence definition and must
be stated. It has no soil coverage.

---

## 2. Per habitat

| habitat | source | scale | per-sample data | status |
| --- | --- | --- | --- | --- |
| infant gut | **TEDDY**, Stewart et al. 2018, *Nature* 562:583–588, DOI 10.1038/s41586-018-0617-x (**confirmed**), PMID 30356187 | 903 infants, >12,000 stool samples, 3–46 months | controlled access (dbGaP) | strong, access is the obstacle |
| adult gut | **American Gut / Microsetta**, McDonald et al. 2018, *mSystems* 3(3), DOI 10.1128/mSystems.00031-18 (**confirmed**) | >10,000 participants | open, via Qiita | strong |
| adult gut, oral, skin, vaginal | **HMP**, Human Microbiome Project Consortium 2012, *Nature* 486:207–214, DOI 10.1038/nature11234 (*unconfirmed*) | 239 individuals, 18 habitats | open | strong for breadth, modest n per site |
| oral | **eHOMD**, Escapa et al. 2018, *mSystems* 3(6), DOI 10.1128/msystems.00187-18 (**confirmed**), 772 species | reference database | not applicable | **taxonomy and species universe only — supplies no prevalence** |
| skin | **Oh et al. 2016**, *Cell* 165:854–866, DOI 10.1016/j.cell.2016.04.008 (**confirmed**) | 12 individuals, 17 body sites, 3 time points | open | **too small for a prevalence estimate**; valuable for site-to-site structure |
| vaginal | **Ravel et al. 2011**, *PNAS*, 396 asymptomatic North American women, five community state types. DOI 10.1073/pnas.1002611107 (*unconfirmed*) | 396 women | open | strong, and the community-state-type framing is standard in the field |
| soil / rhizosphere | **Delgado-Baquerizo et al. 2018**, *Science* 359(6373):320–325, DOI 10.1126/science.aap9516 (**confirmed**) | 237 locations, 6 continents | open | see the mismatch below |

---

## 3. Three problems to settle before collection

**(a) Soil does not fit D34 as written.** Delgado-Baquerizo 2018 reports the *dominant* taxa —
about 2% of taxa accounting for roughly half of soil communities. That is a dominance
criterion, not a detection-prevalence criterion, and the two are not interchangeable. Either
the per-sample data is obtained and prevalence recomputed, or soil needs its own membership
rule and a note in D34 saying why it differs.

**(b) Skin has no large open survey at species level.** Oh 2016 is twelve people. HMP skin is
about 240 subjects but at fewer sites. Skin is the habitat where the 25% cut will rest on the
thinnest evidence, and the 10% sensitivity analysis matters most there.

**(c) TEDDY is access-controlled.** The strongest infant-gut source needs a dbGaP application.
If that is not worth the delay, the alternative is the infant-gut studies already inside
curatedMetagenomicData, at lower n but open and uniformly processed.

---

## 4. What I propose, for approval

**Primary route: compute prevalence from `curatedMetagenomicData` for adult gut, oral, skin
and vaginal**, one pipeline and one detection definition across all four. Add American Gut for
adult gut depth, and Ravel 2011 for vaginal, as the second member of each union.

**Soil and infant gut are handled separately**, because neither fits the primary route: soil
has no equivalent resource and a dominance-based source, and infant gut's best source is
access-controlled.

**eHOMD is used for the oral species universe and taxonomy reconciliation only**, never as a
prevalence source.

If you approve, the collection activity names these sources, fetches them, and writes one
tab-separated file per habitat into `habitat_panels/` with the per-row provenance
`habitats_load()` requires. That closes Q9(b), which unblocks A1.5 and through it K2.
