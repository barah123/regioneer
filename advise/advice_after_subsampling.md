# Advice after the subsampling study

Two things, and the second is more urgent than the first.

1. The kill criterion failed in a narrower sense than reported, and two re-analyses of the
   grid you already have decide whether the statistical contribution lives. Days, no curation.
2. **The surviving finding is not novel.** V1-containing spans outperforming V4 and V3–V4 is
   published, as is H1. This needs checking before anything is re-scoped around it.

---

## 1. What actually failed

Read your own table again:

| depth | mean bias | SD | % optimistic |
| ---: | ---: | ---: | ---: |
| 2 | +0.05 pp | 4.14 pp | 65.2 |
| 5 | −0.03 pp | 3.03 pp | 63.9 |
| 20 | −0.07 pp | 1.56 pp | 54.8 |

The estimator is **unbiased at every depth**, and its **dispersion is strongly and
monotonically predicted by depth** (4.14 → 3.03 → 1.56). Those are the two properties an
uncertainty model needs. What failed is narrower:

- Good-Turing coverage does not predict an *individual block's* error (R² = 0.006).
- A **depth-keyed, two-sided** band does not hold out-of-sample (0.70–0.83 vs nominal 0.95).

Both failures have the same diagnosis — the residual variance is block-specific — and that
diagnosis names its own remedy. A depth-keyed band is **complete pooling across blocks**.
Complete pooling failing in the presence of block heterogeneity is the expected result, not
an informative one.

### Two re-analyses worth running before re-scoping

**(a) A one-sided bound, not a two-sided band.** The operational decision is "run this assay
or abstain", and the costly error is optimism. At depth 2 you have ~zero mean bias but 65.2%
optimistic errors — the error distribution is skewed, with many small optimistic errors and
fewer large pessimistic ones. A symmetric 95% interval is the wrong instrument for a
one-sided decision, and its two-sided coverage failure does not tell you how a 95% **lower
confidence bound** on resolvability behaves. Calibrating only the optimistic tail is a
strictly easier problem, and it is the one §15's abstention rule actually poses.

**(b) Partial pooling.** Fit a hierarchical model with a block-level variance component and
depth as a fixed effect, and evaluate the **posterior predictive** interval for a *new* block
— which is the deployment object, since a new panel's block-specific variance is by
definition unknown. That interval integrates over the block-variance distribution and will be
wider than your depth-keyed band. Wider is not a defeat: the question is whether it covers at
0.95 out-of-sample, which complete pooling cannot.

Both run on the existing 8,000-row grid. Neither needs a genome.

**And if (b) covers but is too wide to be useful, that is still a result** — a precise limit
statement ("resolvability cannot be certified from reference data below N genomes per
species") that the field does not currently have, and that directly grounds the abstention
rule. That is a better paper than a silent re-scope.

### Caveat 1 is more serious than you stated, and it cuts one way

The "truth" is the full reference, which is itself incomplete — so this measures robustness
to further subsampling. Agreed. But note the direction in your own numbers: as depth rises
2 → 20, mean bias moves +0.05 → −0.07 and % optimistic falls 65.2 → 54.8. The estimate becomes
*less* optimistic as references accumulate. Extrapolating that trend past the full reference
implies the full-reference ceiling is itself still optimistic, so **the naive calculator's
error rate is understated here**. The 20.5%-wrong-at-depth-2 figure is a floor. That
strengthens the abstention finding rather than weakening it.

## 2. The surviving finding is published

You wrote that the Step 1 amplicon finding "needs no new curation and is unaffected by any of
this." The first half is true. A targeted PubMed probe (four queries, 20 records screened —
not a systematic review) returned prior work that overlaps it directly. Judged from abstracts;
read the full texts before acting.

**Costa et al., ISME Communications 2024, doi 10.1093/ismeco/ycae034** — the closest. Across
16 plant-associated genera, comparing 16S variable regions against whole-genome data, they
report that V1–V3 is generally more suitable than the widely used V3–V4; that relying on a
single region introduces genus-specific detection biases; and that genus-specific region
choice gives more precise assignments. They describe their approach as a blueprint for
identifying the most discriminating region for genera of interest.

That paper contains, in one place: your Step 1 amplicon finding, your H1, and a statement of
the regioneer concept.

**Graspeuntner-adjacent respiratory work, Scientific Reports 2023, doi
10.1038/s41598-023-30764-z** — V1–V2 had the highest resolving power for identifying
respiratory bacteria by AUC, against V3–V4, V5–V7 and V7–V9. An independent V1-favouring
result in a different body site.

**J Infect Dis 2018, doi 10.1093/infdis/jiy508** — in silico *and* experimental evaluation of
V1–V3, V3–V4 and V4 for species-level resolution of vaginal bacteria, concluding V4 was
optimal there. Opposite direction, different niche — which is itself prior art for
taxon-dependence.

Full screen in `prior_art_region_choice.csv`.

### What this means

The *direction* of your amplicon finding is established, and at least one paper has already
published the per-taxon region-selection concept. Leading with "V1-containing spans beat V4"
would be reviewed as a confirmation in a crowded area.

What none of those papers did — and what your work already has — is the methodology:

- the measured train/test exact-sequence overlap (92%) in this kind of evaluation;
- the fold-matched ambiguity ceiling, and the demonstration that the pooled version does not
  bound the accuracy it is quoted against;
- the finding that difficulty is near-binary on shared haplotypes, with method identity
  explaining a negligible share;
- the quantified failure of coverage-based extrapolation, and a depth-keyed abstention rule
  with an empirical basis.

**That is the defensible paper, and it is a corrective one:** the field is actively publishing
region-choice recommendations derived from evaluations whose train/test sequence overlap is
unmeasured; when that overlap is removed the apparent differences largely vanish, performance
is governed by exact-haplotype collisions, and resolvability cannot be certified below a
measurable reference depth. The V1 result then appears as a *replication* inside a paper whose
contribution is the evaluation framework — which is the correct place for it, and makes the
agreement with Costa et al. a strength rather than a collision.

## 3. Sequence

1. Run (a) and (b) on the existing grid. Days.
2. Read the three papers in full and decide whether the corrective framing holds. Hours.
3. Only then revisit scope. If the paper is the methodological corrective plus a replicated
   amplicon result, the 20 blocks in hand plus a modest extension carry it — 72 was sized for
   a calibration target that may not survive step 1, and for a headline that step 2 has
   already weakened.

Do not re-scope to "a well-weighted calculator" yet. That option stays available and costs
nothing to defer by a week; committing to it now forecloses both the one-sided bound and the
corrective framing, which are the two live routes to a contribution.
