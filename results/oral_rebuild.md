# Oral rebuild on eHOMD — the verdict is confirmed, not overturned

**Date:** 24 November 2026. **Source:** eHOMD taxon table v4.2, retrieved 24 Nov 2026 from
`https://www.homd.org/ftp/taxonomy/HOMD_taxon_table_v4.2.csv` (836 taxa, 631 with at least one
genome, 8,177 genome accessions). **Scripts:** `results/ehomd/`. **Outputs:**
`results/oral_ehomd_mapping.csv`, `results/oral_rebuild_counts.csv`.

## Result

| variant | coverage | K2 at 30% |
| --- | ---: | --- |
| deposit tier, as built (name query) | 14.6% | fires |
| deposit tier, taxid-corrected | **14.6%** | **fires** |
| deposit tier, taxid-corrected, eHOMD genus | **14.6%** | **fires** |
| complete-genome tier, as built | 0.0% | fires |
| complete-genome tier + eHOMD genomes | 5.8% | fires |
| complete-genome tier + eHOMD genomes, eHOMD genus | **8.0%** | **fires** |

**The oral verdict stands.** The source artefact was real and the rebuild was necessary to
establish that it was not the cause. The deposit tier does not move at all; the complete-genome
tier moves from 0.0% to 8.0%, which remains far below the bar and confirms the D43 prediction
that copy-aware analysis is unavailable in oral whatever the rebuild returned.

## What the rebuild recovered, and why it was not enough

**Matching: 133 of 158 oral species (84.2%) mapped to eHOMD.** Four rules were needed, and
three of the four exist because of real conditions in the data rather than sloppiness:

| rule | matched | why it is needed |
| --- | ---: | --- |
| exact name | 105 | — |
| HMT number | 19 | genus reclassified, so the name does not match |
| eHOMD synonym | 8 | wholesale genus revision, e.g. *Prevotella salivae* → *Segatella salivae* |
| genus + epithet | 1 | epithet suffixes, e.g. *nucleatum* → *nucleatum_sensu_stricto* |

**Epithet-only matching was deliberately not used.** It produced a false hit, mapping
*Prevotella oris* to *Actinomyces oris* — different organisms sharing an epithet. Genus
synonyms were taken from eHOMD's own field instead.

**Of the 23 species the name query returned zero for, 10 matched eHOMD and 3 gained
references.** The remaining 13 are strain-code names — *Actinomyces* sp. HMSC035G02,
*Streptococcus* sp. F0442, *Treponema* sp. OMZ 838 — which neither a generic name query nor
eHOMD's HMT scheme resolves.

**After the rebuild, 23 of 158 oral species still have zero 16S deposits and 24 have zero
genomes.** Median depth is 11 deposits and 6 genomes, both below the thresholds. A seven-member
panel clears only if every member clears, so a median of 11 against a bar of 13 produces the
14.6% directly.

## A defect in the taxid route, caught before use

eHOMD supplies an NCBI taxid per taxon, and querying by taxid rather than name avoids the
naming problem. **But eHOMD assigns higher-rank taxids to some unnamed taxa**, and
`txid[Organism:exp]` then returns the entire clade:

| query species | taxid points to | rank | 16S returned |
| --- | --- | --- | ---: |
| Bacteroidetes oral taxon 274 | Bacteroidales | **order** | 5,806 |
| Lachnospiraceae bacterium oral taxon 096 | Lachnospiraceae | **family** | 2,492 |
| [Eubacterium] yurii | Peptostreptococcaceae | **family** | 958 |
| Alloprevotella sp. oral taxon 473 | Alloprevotella | **genus** | 39 |

Taken at face value these would have inflated oral's coverage with clade-level counts. **All
126 taxids were rank-checked and these four excluded**; 122 are species or subspecies rank and
were used.

## A finding that is not about oral coverage

**16 of 158 oral species carry a different genus in current eHOMD taxonomy than in the
MetaPhlAn naming the habitat lists use.** *Prevotella* has been split into *Segatella* and
*Hoylesella*; *Leptotrichia* into *Pseudoleptotrichia*; *Actinomyces* into *Schaalia*;
*Eubacterium* into *Anaerovoracaceae* groups, *Peptoanaerobacter* and *Hornefia*.

**Panel construction is by genus (D38), so this changes which organisms are congeners.** Using
eHOMD's genus assignment rather than MetaPhlAn's raises the complete-genome tier from 5.8% to
8.0% — a real effect, in the direction of better coverage, because reclassification splits
large genera into smaller and better-characterised ones.

This bears on habitats beyond oral and on D38, which names no taxonomy version. It is logged
as an open question rather than acted on.

## What this does not settle

The rebuild establishes that oral's result is not a database artefact. It does not establish
that oral is intrinsically unresolvable — only that **reference coverage in the oral cavity, as
of this retrieval date, cannot support the tool at the declared tolerance**. That is a
statement about the state of public reference data, and it is dated.
