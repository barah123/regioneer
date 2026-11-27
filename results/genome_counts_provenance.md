# A1.0 — reference depth per species, persisted

**Activity:** A1.0, created by `decisions_pack_D13_D21.md` §0. Recovery and persistence only —
**no interpretation, no threshold applied, no decision.**
**Date run:** 18 November 2026. **Retrieval date of the underlying queries:** 18 November 2026.
**Outputs:** `results/genome_counts_by_species.csv` (94 rows), this file,
`results/a1_0_scripts/` (the four scripts and two raw JSON caches, archived verbatim).

## Status: recovered, not re-queried

All five artifacts named in `decisions_pack_D13_D21.md` §0 were still present in `/tmp` and have
been copied into `results/a1_0_scripts/`:

| `/tmp` file | mtime | Role |
| --- | --- | --- |
| `genomes.py` | 2026-11-18 21:19 | NCBI esearch, complete genomes + 16S isolate-group counts |
| `genome_counts.json` | 2026-11-18 21:20 | its output |
| `analyse_genomes.py` | 2026-11-18 21:20 | first analysis (complete vs 16S deposits) |
| `allasm.py` | 2026-11-18 21:36 | second NCBI pass, all assembly levels |
| `asm_levels.json` | 2026-11-18 21:37 | its output — the source of the CSV |
| `an2.py` | 2026-11-18 21:38 | assembly-level comparison |

No NCBI query was re-issued. Both analysis scripts were re-run unchanged and reproduce every
figure quoted in `advice_dataset_provenance.md` exactly (see §4 below).

## Unit of analysis and frame

**Unit:** species. **n = 94**, zero failed queries.
**Frame:** `gLM-screened locked-test species`. The species list is every distinct
`species_query` in `../gLM/Benchmarking Genomic Embeddings for 16S Discrimination/phase4_locked_test/raw_species_test/*.json`
— i.e. the species of gLM's locked test set, which passed the ≥10-target / ≥5-neighbour isolate
screen. Under prospective D19 no number in this file may be quoted as a general rate.

## Columns and their exact provenance

| Column | Source | Exact query / definition |
| --- | --- | --- |
| `species` | gLM locked-test raw records | distinct `species_query` values |
| `complete` | NCBI `db=assembly` esearch | `"<species>"[Organism] AND "Complete Genome"[Assembly Level] AND "latest refseq"[filter]` |
| `chromosome` | NCBI `db=assembly` esearch | `"<species>"[Organism] AND "latest refseq"[filter] AND ("Complete Genome"[Assembly Level] OR "Chromosome"[Assembly Level])` |
| `any_level` | NCBI `db=assembly` esearch | `"<species>"[Organism] AND "latest refseq"[filter]` |
| `deposits_16S` | **local, not NCBI** | count of distinct `isolate_group` values for that `species_query` in gLM's locked-test raw records. Unit is isolate groups, not deposits in the GenBank sense |
| `query_date` | file mtimes above | 2026-11-18 |
| `query_string` | — | the shared organism-level base term. The three assembly columns append the filters shown above; the md is authoritative for which filter produced which column |

## Reproduced figures

Re-run of `an2.py` in conda env `glm-benchmark`, n = 94 of 94:

| source | median | Q1 | Q3 | species with zero |
| --- | ---: | ---: | ---: | ---: |
| complete genomes | 9 | 4 | 22 | 1 (*Paenibacillus alvei*) |
| complete + chromosome | 10 | 4 | 23 | 0 |
| any assembly level | 59 | 22 | 146 | 0 |
| 16S isolate groups | 64 | 22 | 114 | 0 |

Fraction of species at or above each integer depth:

| depth | complete | +chromosome | any level | 16S isolate groups |
| ---: | ---: | ---: | ---: | ---: |
| 5 | 69.1% | 73.4% | 98.9% | 95.7% |
| 12 | 39.4% | 41.5% | 87.2% | 85.1% |
| 20 | 26.6% | 27.7% | 77.7% | 75.5% |
| 63 | 12.8% | 16.0% | 47.9% | 50.0% |

Median multiplier over complete genomes: chromosome-level 1.00×, any assembly level 5.91×,
16S isolate groups 6.18×.

## One discrepancy recorded, not resolved

`decisions_pack_D13_D21.md` §2 tabulates the 5% tolerance row as **52.1%** screened-set coverage
and **12.8%** complete-genome coverage. Those two cells use different integer thresholds for the
same declared depth of 62.8:

| threshold | 16S isolate groups | complete genomes |
| ---: | ---: | ---: |
| 62 | **52.1%** | 14.9% |
| 63 | 50.0% | **12.8%** |

The 52.1% is at 62 and the 12.8% at 63. Both numbers are correct at their own threshold; the row
mixes them. This does not change the assessment of the 5% option on either reading, so it is
recorded here rather than raised as an open question. Whichever threshold convention D13 adopts
should be stated in D13 itself, since 12.4 and 62.8 both require rounding.
