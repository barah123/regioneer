# A1.5 — reference coverage on declared, unselected frames

**Activity:** A1.5. **Date:** 24 November 2026. **n species: 488, 0 failed queries.**
**Outputs:** `results/coverage_by_frame.csv` (30 cells), this file, and two files beyond the
contract named in section 5. Collection and analysis scripts in `results/a1_5/`.

## 1. The frames, each defined in one sentence

| frame | definition |
| --- | --- |
| `adult_gut` | species detected in ≥25% of 16,314 adult and senior stool samples across 81 studies in curatedMetagenomicData 3.20.0 |
| `infant_gut` | species detected in ≥25% of 4,008 newborn and child stool samples across 28 studies in the same resource |
| `oral` | species detected in ≥25% of 857 oral-cavity samples across 9 studies in the same resource |
| `skin` | species detected in ≥25% of 504 skin samples across 6 studies in the same resource |
| `vaginal_PROVISIONAL` | species detected in ≥25% of 96 vaginal samples across 3 studies; **not an approved frame**, see OPEN_QUESTIONS Q10 |

Every frame is also computed at the 10% sensitivity cut; both appear in the CSV under
`prevalence_cut`. **No frame was screened for reference depth.** That is the point of this
activity.

## 2. The tiers, never merged

| tier | definition |
| --- | --- |
| `A_complete_genomes` | complete RefSeq genomes for the species |
| `A+B_curated_16S` | the above plus NCBI RefSeq targeted-loci 16S records, 1,200–1,600 nt |
| `A+B_deposit_16S` | the above plus all GenBank 16S records of 1,200–1,600 nt |

**Deviation recorded.** The contract names "SILVA or equivalent curated full-length 16S
references". SILVA itself requires a multi-gigabyte bulk download and was not used. Rather
than nominate one NCBI source as "the" equivalent, which would be substituting a method, both
are reported as separate tiers. The curated tier is strict and small; the deposit tier is
broad and uncurated.

## 3. Species-level coverage, at the 25% membership cut

| habitat | tier | n | median depth | ≥5 | ≥12 | ≥20 | ≥60 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| adult_gut | A | 113 | 2 | 36.3% | **23.0%** | 16.8% | 7.1% |
| adult_gut | A+B curated | 113 | 4 | 43.4% | 24.8% | 19.5% | 7.1% |
| adult_gut | A+B deposit | 113 | 12 | 77.0% | **51.3%** | 34.5% | 18.6% |
| infant_gut | A | 35 | 25 | 82.9% | **62.9%** | 54.3% | 28.6% |
| infant_gut | A+B curated | 35 | 26 | 82.9% | 68.6% | 60.0% | 28.6% |
| infant_gut | A+B deposit | 35 | 140 | 97.1% | **94.3%** | 88.6% | 65.7% |
| oral | A | 158 | 1 | 19.6% | **9.5%** | 5.7% | 1.3% |
| oral | A+B curated | 158 | 3 | 29.7% | 12.7% | 8.2% | 1.9% |
| oral | A+B deposit | 158 | 10 | 67.1% | **46.8%** | 34.2% | 14.6% |
| skin | A | 37 | 11 | 67.6% | **45.9%** | 29.7% | 5.4% |
| skin | A+B curated | 37 | 14 | 78.4% | 56.8% | 35.1% | 8.1% |
| skin | A+B deposit | 37 | 61 | 100.0% | **89.2%** | 83.8% | 51.4% |
| vaginal_PROV | A | 6 | 26 | 100.0% | 66.7% | 66.7% | 0.0% |
| vaginal_PROV | A+B deposit | 6 | 81 | 100.0% | 100.0% | 83.3% | 50.0% |

The 10% sensitivity cut is in the CSV.

**A unit note, required by D23.** The thresholds 5, 12, 20 and 60 are the contract's, and
12 corresponds to D13's 12.4 in the 16S-deposit tier. For the complete-genome tier D33 gives
the equivalent threshold as **6.2**, not 12.4, because each organism there contributes its
full copy set. The `frac_ge_12` column for tier A therefore does not answer D13's question at
tier A's own threshold. The columns are reported as contracted; the mismatch is recorded, not
corrected.

## 4. Named and unnamed species

**110 of the 488 species, 22.5%, carry no formal species name** — entries such as
*Actinomyces* sp. HMSC035G02 and *Actinobaculum* sp. oral taxon 183. These are organisms
detected often enough in a habitat to pass the 25% cut.

| group | n | median complete genomes | ≥12 complete | zero complete | ≥12 with deposits |
| --- | ---: | ---: | ---: | ---: | ---: |
| named binomials | 378 | 2 | 20.6% | 22.5% | 60.6% |
| unnamed | 110 | **0** | **2.7%** | **84.5%** | **5.5%** |

Five of six unnamed species have no complete genome at all, and 19 of 20 fall below depth 12
even counting every 16S deposit. A screened frame excludes these by construction; an
unselected one does not.

## 5. Beyond the contract: panel-level coverage

A1.5's contract asks for species-level fractions. **K2 is defined on panel coverage**, and a
panel clears a threshold only when every member does, so the two numbers differ. The panel
figures are computed here and kept in this section, separate from the contracted output.
Files: `results/panel_coverage_habitat_frames.csv` and
`results/panel_coverage_congeners.csv`.

### 5a. D34's rule as written produces identical panels

D34 sets no same-genus restriction. A target's neighbours are then the most prevalent other
species in the habitat — **the same set for every target**. All panels in a habitat stand or
fall together on the thinnest shared neighbour, which produces cliff behaviour: adult gut on
the deposit tier reads 51.3% at a cap of 4 neighbours and 0.0% at a cap of 8, because the
eighth most prevalent species falls below the threshold and takes every panel with it.

This is a property of the rule, not of the data, and it was not anticipated when D34 was
written.

### 5b. Panels of congeners, which is what a user faces

Neighbours restricted to species of the same genus present in the habitat. Panels then differ
by target.

| habitat | panels | median neighbours | tier A ≥12 | A+B deposit ≥12 | A+B deposit ≥5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| adult_gut | 74 | 2 | 6.8% | **27.0%** | 59.5% |
| infant_gut | 17 | 3 | 58.8% | **76.5%** | 76.5% |
| oral | 137 | 6 | 0.0% | **6.6%** | 21.2% |
| skin | 28 | 4 | 25.0% | **57.1%** | 100.0% |
| vaginal_PROV | 4 | 3 | 0.0% | 100.0% | 100.0% |

Species with no congener in their habitat at the 25% cut have no panel under this
construction: 65.5% of adult gut species have one, 86.7% of oral, 75.7% of skin, 48.6% of
infant gut.

## 6. Not done here

No comparison is made against any earlier coverage figure, and **no kill criterion is
applied**. K2's threshold sits in `DECISIONS.md` D12 and applying it is not this activity's
task. The panel figures in section 5b are the ones K2 is defined on.
