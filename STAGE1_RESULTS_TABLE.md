# Stage 1 — results table

**Activity:** A1.6, mechanical assembly. **Date:** 19 November 2026.
**Contents:** the headline quantity from each Stage 1 result file, with its unit, frame, n and
source. No interpretation, no synthesis, no kill-criterion judgement, no prose beyond this
table and its column definitions.

**Columns.** `activity` — the activity that produced it. `quantity` — what was measured.
`value` — the number. `unit` — the unit of analysis it is counted in. `frame` — the population
it was computed on. `n` — observations behind it. `source_file` — where it is recorded.

| activity | quantity | value | unit | frame | n | source_file |
| --- | --- | --- | --- | --- | ---: | --- |
| A1.0 | species with ≥12 complete RefSeq genomes | 39.4% | species | gLM-screened locked-test species | 94 | `results/genome_counts_by_species.csv` |
| A1.0 | species with ≥12 any-assembly-level records | 87.2% | species | gLM-screened locked-test species | 94 | `results/genome_counts_by_species.csv` |
| A1.0 | species with ≥12 16S isolate groups | 85.1% | species | gLM-screened locked-test species | 94 | `results/genome_counts_by_species.csv` |
| A1.0 | median complete genomes per species | 9 (Q1 4, Q3 22) | species | gLM-screened locked-test species | 94 | `results/genome_counts_provenance.md` |
| A1.1 | panels with `min_depth` ≥ 12 | 70.0% | panel | gLM-screened locked-test, subsampling-grid panels | 20 | `results/panel_coverage.csv` |
| A1.1 | panels with `min_depth` ≥ 5 / 20 / 60 | 90.0% / 55.0% / 20.0% | panel | gLM-screened locked-test, subsampling-grid panels | 20 | `results/panel_coverage.csv` |
| A1.1 | panels with `min_depth` ≥ 12 | 63.6% | panel | gLM-screened locked-test, all panels | 22 | `results/panel_coverage.csv` |
| A1.1 | panels with `min_depth` ≥ 12 | 66.7% | panel | gLM-screened phase-2 development, species-rank, D24 and D25 applied | 30 | `DECISIONS.md` D32 |
| A1.1 | panels with `min_depth` ≥ 5 / 20 / 60 | 83.3% / 46.7% / 33.3% | panel | gLM-screened phase-2 development, species-rank, D24 and D25 applied | 30 | `DECISIONS.md` D32 |
| A1.2 | wrong-call rate, truth not resolvable | 0.1519 | evaluation | gLM-screened, ragged-depth grid | 28,600 | `results/ragged_depth_k.csv` |
| A1.2 | wrong-call rate at k = 1 / 2 / 3 thinned neighbours, depth 2 | 0.1198 / 0.1851 / 0.2246 | evaluation | gLM-screened, neighbours thinned, minimum held fixed | 1,820 / 2,220 / 1,140 | `results/ragged_depth_k_models.md` |
| A1.2 | AIC, error ~ `min_depth` minus error ~ `mean_depth` | +768.6 (favours `mean_depth`) | cell: panel × span × thinned set × depth | gLM-screened, truth not resolvable | 28,600 | `results/ragged_depth_k_models.md` |
| A1.2 | held-out AUC, `min_depth` vs `mean_depth` | 0.7735 vs 0.6178 | held-out panel | gLM-screened, 4/4 panel splits | 200 splits, 8 panels | `results/ragged_depth_k_models.md` |
| A1.2 | r(`min_depth`, `mean_depth`), pooled within panel | 0.149 | evaluation | gLM-screened, ragged-depth grid | 34,400 | `results/ragged_depth_k_models.md` |
| A1.3 | out-of-sample one-sided 95% coverage, median | 0.9507 | split of 20 blocks into 10 and 10 | gLM-screened subsampling grid | 1,000 splits | `results/onesided_coverage.md` |
| A1.3 | the same, worst split | 0.6803 | split | gLM-screened subsampling grid | 1,000 splits | `results/onesided_coverage.md` |
| A1.4(c) | out-of-sample one-sided 95% coverage, median | 0.9975 | leave-one-block-out fold | gLM-screened subsampling grid | 20 folds, 8,000 rows | `results/hier_coverage.md` |
| A1.4(c) | the same, worst fold | 0.5725 | fold | gLM-screened subsampling grid | 20 folds | `results/hier_coverage.md` |
| A1.4(c) | median two-sided interval width | 12.081 pp of the ceiling | fold | gLM-screened subsampling grid | 8,000 rows | `results/hier_coverage.md` |
| A1.4(c) | between-block intercept SD, tau | 0.218 to 0.385 pp | block | gLM-screened subsampling grid | 20 folds | `results/hier_coverage.md` |
| A1.4(b) | (block, span) groups with zero dispersion | 43 of 80 (53.8%) | block-span pair | gLM-screened subsampling grid | 80 groups | `results/a1_4_route_b.md` |
| A1.4(b) | SD of the group random effect on log-sigma, zero-dispersion groups excluded | 0.8426 | block-span pair | gLM-screened, non-degenerate pairs | 37 groups | `results/a1_4_route_b.md` |
| D26 | blocks with at least one span resolvable at full depth | 85.0% | block | gLM-screened subsampling grid | 20 | `DECISIONS.md` D26 |
| A1.5 | coverage on a declared unselected frame | **not produced** | species | — | — | blocked: needs the Stage 4 habitat species lists |

## Column note on one row

The A1.1 development-frame rows are sourced to `DECISIONS.md` D32 rather than to
`results/panel_coverage_summary.md`, because the summary file reports the readings as computed
before D24 and D25 fixed which of them is the headline. The underlying CSV is unchanged and
supports all readings.
