# curatedMetagenomicData — tested, not described

**Date:** 23 November 2026. **Version installed locally: 3.20.0**, Bioconductor 3.23.
Already present on this machine; no installation needed.

This file corrects three things I stated in `results/a4_candidate_sources.md` from a search
result rather than from the data.

## It works end to end

Downloading one study's species table and computing prevalence took **4 seconds**: 291 skin
samples, 1,111 taxa, abundances summing to 100 per sample. Prevalence at detection above zero
is a single line of code from there. The resource delivers exactly what D34 needs.

## Scale: 22,588 samples, 93 studies, 141 metadata columns

| body site | samples | studies |
| --- | ---: | ---: |
| stool | 21,030 | — |
| oral cavity | 857 | 9 |
| skin | 504 | 6 |
| vagina | **96** | 3 |
| nasal cavity | 93 | — |
| milk | 8 | — |

## Correction 1 — it is overwhelmingly a gut resource

I described it as covering "adult gut, oral, skin and vaginal" as though evenly. It does not:
93% of its samples are stool. The non-gut sites are thin, and one is unusable.

## Correction 2 — vaginal coverage is too thin to use

**96 samples across 3 studies**, 67 of them from HMP alone. Ravel 2011 has 396 women. My
recommendation to use curatedMetagenomicData for vaginal was wrong on the numbers:
**Ravel 2011 should be the primary vaginal source**, not the secondary one.

## Correction 3 — infant gut does not need TEDDY

I flagged TEDDY's dbGaP access as an obstacle. It need not be. curatedMetagenomicData holds
**4,008 infant and child stool samples across 28 studies**, openly, uniformly processed:

| study | samples |
| --- | ---: |
| ShaoY_2019 | 1,470 |
| VatanenT_2016 | 785 |
| BrooksB_2017 | 408 |
| BackhedF_2015 | 301 |
| HMP_2019_ibdmdb | 250 |
| YassourM_2018 | 155 |

That is a larger and more diverse open set than a single controlled-access cohort, and it is
on the same pipeline as the other habitats. **TEDDY is no longer on the critical path**, and
the dbGaP application can be dropped or deferred.

## What a 25% cut actually selects

On the 291-sample skin study, as a worked example:

| cut | species selected |
| --- | ---: |
| ≥ 25% | **42** |
| ≥ 10% | 147 |
| ≥ 1% | 687 |

The top of the 25% set: *Cutibacterium acnes* 0.948, *Staphylococcus epidermidis* 0.948,
*Malassezia restricta* 0.835, *S. capitis* 0.718, *C. granulosum* 0.687, *S. hominis* 0.636.

These are the organisms a dermatology reader would expect at the top of a skin list, which is
a sanity check on the pipeline rather than a result. Note that 42 neighbours is a large panel:
D34 sets no cap, and `panels_suggest()` has a `max_neighbours` option that records what it
drops. Whether to cap, and at what, is a further threshold and not mine to set.

## Two things to settle before collection

**The detection floor is part of the prevalence definition.** "Detected" here means a non-zero
MetaPhlAn relative abundance, and that pipeline has its own internal threshold. D34 says
prevalence means detection at all; this makes that concrete, and the definition recorded in
each habitat file must say so rather than saying "detected".

**Fungi are included.** *Malassezia restricta* and *M. globosa* appear in the skin list above.
Regioneer is a 16S tool and 16S does not amplify fungi. Eukaryotes must be filtered out before
a neighbour panel is built, or the tool will be asked to resolve organisms its assay cannot
see. This was not anticipated in D34 and is worth an explicit line in the collection activity.

## Revised proposal

| habitat | primary source | note |
| --- | --- | --- |
| adult gut | curatedMetagenomicData, stool, adult | 15,580 adult samples |
| infant gut | curatedMetagenomicData, stool, newborn and child | 4,008 samples, 28 studies, open — TEDDY not needed |
| oral | curatedMetagenomicData, oral cavity | 857 samples, 9 studies |
| skin | curatedMetagenomicData, skin | 504 samples, 6 studies, the thinnest human habitat |
| vaginal | **Ravel 2011** | 396 women, against 96 samples in cMD |
| soil | **unresolved** | no equivalent resource; the dominance-versus-prevalence mismatch stands |

Five of six habitats come from one uniformly processed pipeline. Soil remains the outstanding
problem and vaginal is the one justified departure.
