# Taxonomy-version checks: the vaginal verdict, and the other habitats

**Date:** 24 November 2026. All counts retrieved today.

## 1. The urgent check — *L. jensenii* and *L. mulieris*

**The vaginal verdict is safe. The count of 9 is already post-split.**

| species | complete RefSeq genomes | 16S deposits |
| --- | ---: | ---: |
| *L. crispatus* | 47 | — |
| *L. iners* | 30 | — |
| *L. gasseri* | 28 | — |
| **L. jensenii** | **9** | 39 |
| *L. mulieris* | **3** | 4 |
| *L. paragasseri* | 8 | 104 |

*L. mulieris* carries its own 3 complete genomes under current NCBI taxonomy, so the split is
already reflected in the records. The 9 attributed to *L. jensenii* are jensenii after the
reclassification, not before it. **9 ≥ 7 clears, and vaginal's 100% stands.**

## 2. But the check surfaces a worse exposure, in the other direction

***L. mulieris* is absent from the curatedMetagenomicData species table.** The only "mulieris"
present is *Mobiluncus mulieris*, an unrelated organism. *L. paragasseri* **is** present, so
the profiler's database carries the *gasseri* split but not the *jensenii* split.

**The consequence is a version mismatch inside a single row of the habitat list.** For
*L. jensenii*:

- **Prevalence 0.458 is pre-split** — any *L. mulieris* in those samples is counted as
  *jensenii*, because the profiler cannot call it.
- **Reference depth 9 is post-split** — it counts jensenii genomes only, with mulieris
  excluded.

Two numbers about the same row, computed under different taxonomy versions. This is D11's
unit check applied to taxonomy version rather than to unit, and the project has no standing
check for it.

**Direction of the risk.** If the profiler's database were updated, *L. mulieris* would appear
as a separate vaginal species with **3 complete genomes**, failing the ≥7 threshold. Every
*Lactobacillus* panel would contain it, and **vaginal would flip from 100% to 0%**.

The magnitude is not measurable from the data in hand: the profiler cannot report how much of
the *jensenii* signal is actually mulieris, which is precisely the reason the mismatch exists.
**The risk is identified and unquantified, and that should be stated wherever vaginal's
complete-genome figure appears.**

## 3. Skin uses current naming — the *Cutibacterium* concern does not apply

The skin habitat list at the 25% cut contains **only *Cutibacterium***: *C. acnes* 0.940,
*C. granulosum* 0.683, *C. namnetense* 0.431, *C. modestum* 0.278. No *Propionibacterium*.
The lists use post-2016 naming.

The four-member *Cutibacterium* / *Propionibacterium freudenreichii* panel is from the **gLM
block definitions**, which predate this project and are development-only under D17. It is not
a habitat panel and does not bear on the skin verdict.

## 4. Three habitats carry both sides of a split genus

| habitat | split pair, both present |
| --- | --- |
| adult gut | *Bacteroides* and *Phocaeicola* |
| infant gut | *Bacteroides* and *Phocaeicola* |
| oral | *Actinomyces* and *Schaalia* |
| skin, vaginal | none |

Where a genus has been split and the profiler carries both names, **former congeners now sit
in different genera and the congener rule separates them**. *Phocaeicola vulgatus* was
*Bacteroides vulgatus*; it is a close relative of the *Bacteroides* species it no longer shares
a genus with, and it is no longer in their panels.

**This makes panels smaller where a genus has split, which raises measured coverage.** The
direction is the opposite of the oral case, where reclassification into better-characterised
genera raised coverage by improving reference depth. Here it raises coverage by shrinking the
panel, which is not a real improvement in resolvability.

Neither effect has been separated from the other, and both are properties of the taxonomy
version rather than of the organisms.
