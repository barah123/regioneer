# habitat_panels/

**Built 23 November 2026** under D34 (membership rule), D35 (sources) and D36 (exclusions and
the prevalence definition). Four habitats are complete; the fifth is provisional.

| file | habitat | samples | studies | species ≥25% | rows (≥10%) |
| --- | --- | ---: | ---: | ---: | ---: |
| `adult_gut.tsv` | adult gut | 16,314 | 81 | 113 | 206 |
| `infant_gut.tsv` | infant gut | 4,008 | 28 | 35 | 98 |
| `oral.tsv` | oral | 857 | 9 | 158 | 222 |
| `skin.tsv` | skin | 504 | 6 | 37 | 112 |
| `vaginal_PROVISIONAL.tsv` | vaginal | 96 | 3 | 6 | 14 |

Each file keeps every species down to the **10% sensitivity cut** so both cuts can be applied
without refetching. The 25% figure is the D34 membership cut.

**Soil and rhizosphere is absent by decision**, not by omission. D35 drops it from v1: its
best source measures taxon dominance rather than detection prevalence, which is a different
quantity from the one D34 requires.

**`vaginal_PROVISIONAL.tsv` is not approved.** D35 names Ravel 2011 for this habitat, and
Ravel reports prevalence stratified by community state type rather than overall. The file was
built from curatedMetagenomicData's 96 vaginal samples so the gap is visible rather than
blank. See `OPEN_QUESTIONS.md` Q10, which also records the larger finding: the vaginal
microbiome is structured into five community state types, so a single vaginal panel averages
across communities that genuinely differ.

## Provenance carried on every row

`habitat`, `species`, `prevalence`, `n_samples`, `survey` (every contributing study named),
`survey_doi`, `prevalence_definition`, `taxonomy_version`, `retrieval_date`.

The prevalence definition names its pipeline, per D36(b): a non-zero MetaPhlAn relative
abundance in that sample, under curatedMetagenomicData 3.20.0. "Detected" without a named
pipeline is not reproducible.

**Eukaryotes are excluded**, per D36(a): 23, 23, 11 and 21 fungal rows removed from adult gut,
infant gut, oral and skin respectively. 16S does not amplify fungi, so a panel containing them
would ask the tool to resolve organisms its assay cannot observe.

## Rebuilding

`Rscript results/a4_build_habitats.R` from the repository root. Requires
curatedMetagenomicData 3.20.0.

## Verified on load

All five files pass `habitats_load()` and carry `unit = "species-habitat"`. A worked panel:
*Staphylococcus epidermidis* in skin at the 25% cut, capped at 8 neighbours, returns
*Cutibacterium acnes*, *S. capitis*, *C. granulosum*, *Micrococcus luteus*, *S. hominis*,
*Streptococcus mitis*, *Corynebacterium pseudogenitalium* and *Moraxella osloensis*, with 28
further candidates recorded as dropped by the cap rather than discarded silently.
