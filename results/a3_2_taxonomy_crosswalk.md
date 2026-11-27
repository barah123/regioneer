# A3.2 — Taxonomy crosswalk for the habitat panel species

**Date:** 24 November 2026.
**Activity:** A3.2, Stage 3 reference layer. Taken first at the project lead's direction,
because the crosswalk gates panel membership: D46's union-over-versions rule cannot be applied
without it, and D44 requires both sources' versions declared.

**Output:** `results/taxonomy_crosswalk.tsv` — 488 rows, one per unique species label in
`habitat_panels/*.tsv`, 24 columns.
**Scripts:** `results/a3_2/fetch_taxonomy.py` (retrieval, one cached JSON per species in
`results/a3_2/cache/`), `results/a3_2/build_crosswalk.py` (table and summary).
**Summary file:** `results/a3_2/crosswalk_summary.json`.

**Unit of analysis:** the species label, as it appears in the habitat panel files. 488 labels.
**Frame:** every species in the five habitat panel files, with no prevalence cut. The panel
counts in §4 are the one exception and name their own cut.
**Taxonomy versions on every row (D44):**

- prevalence and membership — MetaPhlAn as shipped in curatedMetagenomicData 3.20.0
- reference and panel side — NCBI taxonomy retrieved **2026-11-24**, which is the date D44
  declares; eHOMD v4.2 for oral

---

## 1. What the table carries

| column group | columns |
| --- | --- |
| label and frame | `label`, `habitats`, `max_prevalence` |
| declared versions | `taxonomy_version_prevalence`, `taxonomy_version_reference`, `ncbi_retrieved` |
| current NCBI circumscription | `ncbi_taxid`, `ncbi_name`, `ncbi_rank`, `ncbi_genus`, `ncbi_family` |
| MetaPhlAn circumscription | `label_genus` |
| prior circumscriptions | `prior_genus_synonym`, `prior_genus_name`, `prior_genus_includes` |
| eHOMD v4.2 | `ehomd_hmt_id`, `ehomd_name`, `ehomd_genus`, `ehomd_taxid` |
| provenance | `matched_query_form`, `resolver`, `n_ncbi_hits` |
| audit | `flags`, `note` |

Prior genera are in **three separate columns, by the NCBI name class they came from**, because
the classes do not mean the same thing and merging them would decide something this activity may
not decide:

- `prior_genus_synonym` — from `<Synonym>` and `<EquivalentName>`. Prior names for *this*
  organism. This is what D46's wording describes.
- `prior_genus_name` — from `<Name>`/`DispName`. Contains authority-bearing binomials, but also
  strain designations and culture-collection codes, so it is parsed conservatively and kept
  apart.
- `prior_genus_includes` — from `<Includes>`. These are *other* taxa absorbed into this one, not
  prior names for it. *Achromobacter xylosoxidans* lists `Flavobacterium sp. 650` here. Reading
  this class as a prior circumscription would put *Flavobacterium* into *Achromobacter* panels.

---

## 2. Two retrieval findings that determined how the script works

### 2.1 NCBI's name index carries current names only. Prior names are not searchable.

`esearch db=taxonomy` on a retired binomial returns **zero hits**, with or without
`[All Names]`, and an epithet alone returns zero as well. The record still exists and still
carries the retired name:

| query | hits | the record that holds the name |
| --- | ---: | --- |
| `Prevotella copri` | 0 | taxid **165179** `Segatella copri`, `Synonym: Prevotella copri Hayashi et al. 2007` |
| `Bacteroides vulgatus` | 0 | taxid **821** `Phocaeicola vulgatus`, `Synonym: Bacteroides vulgatus Eggerth and Gagnon 1933 (Approved Lists 1980)` |
| `copri` | 0 | — |
| `Prevotella copri[All Names]` | 0 | — |

This cuts both ways and both ways matter here:

- **Deriving prior genera** — the thing D46's union rule needs — is only possible by fetching
  the *current* record and reading `OtherNames`, then stripping the trailing authority string.
  That is how `prior_genus_*` is built.
- **Resolving a panel label that is itself a retired name** is impossible by forward search.
  **41 of 488 labels (8.4%) returned zero hits under every label form tried.**

41 unresolved labels would have blocked A3.1 extraction for those species, including
*Prevotella copri*, one of the most prevalent adult-gut species in the frame. They were resolved
using NCBI's Datasets v2 taxonomy-name endpoint, which does index retired names. **38 of the 41
resolved; 3 did not.** The endpoint is the same declared source (D44) reached by a different
official NCBI route, and it is used **only to obtain a taxid** — every field in the crosswalk
still comes from the `efetch` record for that taxid, so no row mixes two retrieval routes. The
route is recorded per row in `resolver` and flagged
`label_is_a_retired_name_resolved_by_datasets_endpoint`.

### 2.2 D44's worked example does not hold, though the panel data is unaffected

D44 motivates the crosswalk with "a user typing *Prevotella melaninogenica* resolves to
*Segatella*". **As retrieved today, NCBI has not moved melaninogenica.** The genus *Segatella*
exists (taxid 2974251, Prevotellaceae), and *copri* has been moved into it, but taxid **28132**
is still `Prevotella melaninogenica` with no *Segatella* synonym.

The habitat panels label this species *Prevotella melaninogenica*, which resolves exactly, with
no flags. So **no panel number is affected.** What fails is the illustration in D44's text, not
the data. Recorded here because the example will be read as a statement about the source.

---

## 3. The audit: every label is in the table, flagged, never dropped

488 rows in, 488 rows out. A3's forbidden clause is *"Do not resolve a taxonomy disagreement in
whichever direction improves any downstream number. Record both labels and flag the conflict."*
Both labels are present on every conflicting row and nothing is resolved below.

| flag | rows |
| --- | ---: |
| `label_not_a_plain_binomial` | 109 |
| `oral_species_with_no_ehomd_mapping` | 89 |
| `genus_differs_from_metaphlan_label` | 48 |
| `name_differs_from_metaphlan_label` | 41 |
| `label_is_a_retired_name_resolved_by_datasets_endpoint` | 38 |
| `genus_not_a_lineage_rank` | 21 |
| `ehomd_taxid_differs_from_resolved_taxid` | 18 |
| `matched_only_after_label_alteration` | 15 |
| `ehomd_genus_differs_from_ncbi_genus` | 14 |
| `no_ncbi_record` / `zero_hits_all_query_forms` | 3 |
| `ncbi_rank_is_strain` | 1 |
| `ncbi_rank_is_subspecies` | 1 |
| `multiple_ncbi_hits` | 1 |

### 3.1 The three labels that remain unresolved

| label | habitats | what it is |
| --- | --- | --- |
| *Ruminococcus bicirculans* | adult_gut, infant_gut | a real species name; neither endpoint carries it |
| `genus:Enterobacter` | infant_gut | **a genus-level row in a species column** |
| `genus:Streptococcus` | adult_gut, oral, skin | **a genus-level row in a species column** |

The last two are a defect in the habitat panel files, not a taxonomy problem. Under the current
naming rule their first token is the whole string `genus:Streptococcus`, so they match no
congener and contribute no panel. Correcting them changes panel membership, which is a frame
decision — recorded as **Q20**, not fixed here.

### 3.2 Labels that matched only after alteration (15)

All `[Genus] epithet` provisional-placement labels, plus one MetaPhlAn SGB suffix. Three of the
15 land on a different current name:

| label | resolves to | taxid |
| --- | --- | ---: |
| `[Clostridium] spiroforme` | *Thomasclavelia spiroformis* | 29348 |
| `[Ruminococcus] gnavus` | *Mediterraneibacter gnavus* | 33038 |
| `[Ruminococcus] torques` | *Mediterraneibacter torques* | 33039 |
| `Adlercreutzia equolifaciens_1` | *Adlercreutzia equolifaciens* | 446660 |
| the other 11 | unchanged, brackets retained by NCBI too | — |

### 3.3 Two rows whose record is not at species rank

| label | resolved record | rank |
| --- | --- | --- |
| *Clostridium bolteae* CAG:59 | *Enterocloster bolteae* CAG:59 (1263064) | **strain** |
| *Kocuria indica* | *Kocuria marina* subsp. *indica* (1049583) | **subspecies** |

Both are carried with the rank stated. Neither is promoted or demoted to species.

### 3.4 eHOMD v4.2 against NCBI, for oral (14 genus conflicts)

Both labels are recorded on every row; neither source is preferred.

| label | NCBI genus | eHOMD genus |
| --- | --- | --- |
| *Haemophilus parainfluenzae* | **Parahaemophilus** | Haemophilus |
| *Haemophilus parahaemolyticus* | **Pseudohaemophilus** | Haemophilus |
| *Haemophilus paraphrohaemolyticus* | **Pseudohaemophilus** | Haemophilus |
| *Haemophilus sputorum* | **Pseudohaemophilus** | Haemophilus |
| *Selenomonas flueggei* | **Centipeda** | Selenomonas |
| *Selenomonas noxia* | **Centipeda** | Selenomonas |
| *Leptotrichia* sp. oral taxon 212 | Leptotrichia | **Pseudoleptotrichia** |
| *Leptotrichia* sp. oral taxon 215 | Leptotrichia | **Pseudoleptotrichia** |
| *Actinomyces* sp. oral taxon 180 | Actinomyces | **Schaalia** |
| *Actinomyces* sp. oral taxon 181 | Actinomyces | **Schaalia** |
| *Prevotella* sp. oral taxon 299 | Prevotella | **Hoylesella** |
| *Actinobaculum* sp. oral taxon 183 | Actinobaculum | **Peptidiphaga** |
| *Bacteroidetes* oral taxon 274 | Bacteroidetes | Paludibacteraceae [G1] |
| *Lachnospiraceae* bacterium oral taxon 096 | Lachnospiraceae | Lachnospiraceae [G2] |

The conflicts run in **both directions** — eHOMD ahead of NCBI on six rows, behind it on six —
so no single preference is the conservative one. These are genus assignments, so each one moves
panel membership. Recorded as **Q19**.

**Coverage of the eHOMD source.** Of the 222 oral panel labels, **133 have an eHOMD v4.2
mapping and 89 do not** (`results/oral_ehomd_mapping.csv`, 488-label frame). D44 declares eHOMD
v4.2 as the oral reference-side version; it covers 59.9% of the oral labels. Also in **Q19**.

---

## 4. D46's measured table reproduces exactly — but not from its own wording

This is the finding that stops the activity here.

### 4.1 Reproduction

`panel_level2.py`'s construction, at the 0.25 prevalence cut, with a panel counted where a target
has at least one congener. **Panel counts, not coverage percentages** — the scope D46 was
measured under was not established until now, so no coverage figure is recomputed.

| habitat | species at the cut | current naming | **D46's "union"** | reconstruction |
| --- | ---: | ---: | ---: | ---: |
| adult_gut | 113 | 74 | **76** | **76** |
| infant_gut | 35 | 17 | unchanged | **17** |
| oral | 158 | 137 | **138** | **138** |
| skin | 37 | 28 | unchanged | **28** |
| vaginal (provisional) | 6 | 4 | unchanged | **4** |

All five reproduce. The scope that reproduces them is:

> MetaPhlAn label genus **∪** NCBI current genus **∪** the two hand-identified split pairs
> *Bacteroides*/*Phocaeicola* and *Actinomyces*/*Schaalia*, which are the pairs listed in
> `results/taxonomy_version_checks.md` §4.

Both halves are load-bearing and neither alone reproduces the table. The two pairs alone give
adult gut 74 → **74**; the NCBI current genus alone gives oral 137 → **137**. Adult gut's +2
comes from reconciling the two declared versions' *current* genera, not from any prior name.
Oral's +1 comes from the *Actinomyces*/*Schaalia* pair.

### 4.2 The disagreement

D46's rule text is:

> **An organism is a congener of the target if it is one under either the current or the prior
> circumscription.**

Applied systematically — prior genera taken from every panel species' NCBI `<Synonym>` and
`<EquivalentName>` entries, which is the name class that holds prior names for the organism
itself — that wording gives different numbers:

| habitat | current naming | D46 as measured | **D46's wording, applied systematically** |
| --- | ---: | ---: | ---: |
| adult_gut | 74 | 76 | **87** |
| infant_gut | 17 | 17 | **30** |
| oral | 137 | 138 | **146** |
| skin | 28 | 28 | **31** |
| vaginal (provisional) | 4 | 4 | **4** |

Both numbers are reported, as the reporting rules require. Neither supersedes the other. The
computations differ in exactly one respect: **D46 was measured on two prior circumscriptions
identified by hand; its wording admits every prior circumscription NCBI records.**

Adding `prior_genus_name` changes nothing (87/30/146/31/4 unchanged). Adding
`prior_genus_includes` moves oral 146 → 148 only.

### 4.3 Why the systematic reading inflates, and why that is not noise

NCBI's synonym lists reach back to nineteenth- and early twentieth-century names, when several
genera were wastebaskets. Prior genera claimed by the most panel species:

| prior genus | panel species claiming it |
| --- | ---: |
| *Bacteroides* | 37 |
| *Eubacterium* | 20 |
| *Clostridium* | 17 |
| *Prevotella* | 16 |
| *Bacillus* | 12 |
| *Pseudobacterium* | 11 |
| *Bacterium* | 9 |
| *Haemophilus* | 9 |
| *Ristella* | 9 |
| *Micrococcus* | 9 |

60 of the 91 distinct prior genera are claimed by exactly one species and can change nothing.
The merges come from the top of this list. Concretely, under the systematic reading:

- *Escherichia coli* carries prior genera *Bacterium* (from *Bacterium coli*) and *Bacillus*,
  which makes it a congener of *Klebsiella pneumoniae*, *Faecalibacterium prausnitzii*,
  *Flavonifractor plautii* and *Cutibacterium acnes*.
- *Eikenella corrodens* carries *Bacteroides* (from *Bacteroides corrodens*), joining every
  *Bacteroides* panel in oral.
- *Parvimonas micra* carries *Streptococcus*, *Peptococcus*, *Peptostreptococcus*, *Micromonas*
  and *Diplococcus*, joining every *Streptococcus* panel in oral.
- *Veillonella parvula* carries *Micrococcus* (from *Micrococcus parvulus*, 1898), joining
  *Staphylococcus epidermidis* and *Micrococcus luteus* in skin.

D46's stated justification — "the union **can only add confusers, never remove them**, so it
cannot inflate coverage" — is correct in direction under either reading. The direction is not
the issue. The issue is magnitude: the systematic reading adds 13 panels to adult gut and 13 to
infant gut, a habitat D46 records as unchanged, by way of genus names abandoned a century ago.

### 4.4 This is not a decision this activity may take

Fixing the scope of "prior circumscription" is choosing which frame a result is computed on, and
D46 is a frozen decision. Recorded as **Q18**. No downstream number is recomputed under any
scope, and `abstain()` and the refusal rule are untouched.

*Resolved by the project lead on 24 November 2026, the same day. §7 records the bound and
measures it.*

---

## 5. Resolution of Q18, Q19 and Q20 — the family bound

The project lead resolved all three on 24 November 2026 and directed that the family assignments
be verified against the data rather than taken on instruction. This section reports what the
verification found.

### 5.1 The bound

> Include a prior genus only when the prior and current genus sit in the same family under the
> declared taxonomy.

The stated principle: a genus split within a family is a phylogenetic refinement among organisms
that remain close relatives, which is exactly the case where removing the organism from the panel
loses a true confuser. A reassignment that crosses families corrects a historical error, and the
two organisms were never close. The requirement was that the bound be **derivable** rather than
hand-listed, because the measured table in §4.1 depended on two pairs named by hand, which
neither scales nor reproduces.

Q19 extends the same principle one level out: union the congener relations from eHOMD and NCBI
rather than choosing between them, subject to the same bound. Q20 drops the two genus-level rows.

### 5.2 Three resolution defects, found by checking output

Families were fetched for all 272 genus names the crosswalk mentions. The first two passes were
wrong, in three separate ways, each found by inspecting the result rather than by reasoning about
the method:

| defect | example | effect |
| --- | --- | --- |
| Cross-kingdom homonyms, 11 names | `Bacillus` → taxid 55087, a stick insect; `Rothia` → an insect; `Kingella` → a plant | wrong family |
| Within-bacteria homonyms surviving a `Bacteria[Subtree]` filter | `Rhodococcus` → 102231, a cyanobacterium, ahead of 1827 | wrong family |
| The Datasets name endpoint answering with eukaryotes | `Sphaerophorus` → a lichen-forming fungus; `Spironema` → a protist | eukaryotic family in the table |

This was not cosmetic. *Rothia*, *Kingella* and *Centipeda* are real oral genera, and a homonym's
family silently **excludes** a prior genus the bound should retain. `resolve_genus_families.py`
now fetches every candidate, keeps only prokaryotic ones, and assigns a family only when exactly
one candidate has genus rank. Where more than one does, it records both and assigns none.

### 5.3 The six named pairs, checked against the records

All six fall the way the project lead predicted. Families from each genus's own NCBI record,
retrieved 24 Nov 2026 — D44's declared reference version.

| prior genus | family | current genus | family | same family |
| --- | --- | --- | --- | --- |
| *Bacteroides* | Bacteroidaceae | *Phocaeicola* | Bacteroidaceae | yes |
| *Prevotella* | Prevotellaceae | *Segatella* | Prevotellaceae | yes |
| *Actinomyces* | Actinomycetaceae | *Schaalia* | Actinomycetaceae | yes |
| *Micrococcus* | Micrococcaceae | *Veillonella* | Veillonellaceae | no |
| *Bacillus* | Bacillaceae | *Escherichia* | Enterobacteriaceae | no |
| *Bacterium* | none — taxid 1869227 is a species | *Cutibacterium* | Propionibacteriaceae | no |

The bound acts per pair, not per genus. *Micrococcus* is **retained** for *Rothia mucilaginosa*,
both Micrococcaceae, and excluded for *Veillonella*. A genus blacklist could not do that.

### 5.4 What the bound measures

Unit of analysis: one target species in one habitat. Frame: the 488 habitat panel labels at the
0.25 prevalence cut, Q20's two rows excluded. Construction from `results/a1_5/panel_level2.py`.
Source: `results/a3_2/family_bound_summary.json`.

| scope | adult_gut | infant_gut | oral | skin | vaginal |
| --- | ---: | ---: | ---: | ---: | ---: |
| current naming only | 74 | 17 | 137 | 28 | 4 |
| D46 as measured, two hand-named pairs | 76 | 17 | 138 | 28 | 4 |
| **family bound (D46 + Q18 + Q19)** | **76** | **17** | **140** | **28** | **4** |
| 1980 Approved Lists in place of the family bound | 84 | 26 | 145 | 28 | 4 |
| unbounded synonym union (§4.2) | 87 | 30 | 146 | 31 | 4 |
| species at the cut | 113 | 35 | 157 | 37 | 6 |

**The bound derives the hand-named table and finds one pair it missed.** Membership is identical
to §4.1 in four of five habitats, with no losses anywhere. Oral gains two: *Arachnia propionica*
(prevalence 0.438) and *Cutibacterium acnes* (0.289), both formerly *Propionibacterium*, both
Propionibacteriaceae, and each other's only congener in oral. *C. acnes* also carries prior
genera *Bacillus* and *Corynebacterium*; the bound drops both and keeps *Propionibacterium*, so
one species shows it separating a true prior from two false ones.

Of the 292 synonym-class claims, 83 are retained and 209 excluded: 161 different family, 36 no
prokaryotic genus record under the name, 10 resolving to a rank other than genus, 1 ambiguous,
1 on a species with no NCBI family. The per-claim audit is `results/prior_genus_family_audit.tsv`.

### 5.5 Which name classes count — no longer a decision

The bound was applied to `<Synonym>` alone, to `<Synonym>`+`<Name>`, and to all three classes
including `<Includes>`. All three give 76/17/140/28/4. The class-scope question dissolves rather
than being chosen.

### 5.6 The 1980 cross-check does not corroborate — it disagrees in both directions

The project lead offered the Approved Lists of Bacterial Names of 1 January 1980 as a sensitivity.
Over the same 292 claims:

| | family bound retains | family bound excludes |
| --- | ---: | ---: |
| **has standing (Approved Lists or post-1980)** | 67 | **88** |
| **no standing or unknown** | 16 | 121 |

The two rules are **not nested and not close substitutes**. The date rule excludes the 1898 names
as expected, but leaves the bulk of the wastebasket in place, because the wastebasket genera were
themselves validly published and on the Approved Lists: *Bacteroides* keeps 22 claims across 16
families, *Eubacterium* 19 across 8, *Clostridium* 14 across 6. It lands at 84/26/145/28/4 —
closer to the unbounded reading than to the family bound. Reported here as a measured contrast,
not as support for the family bound.

### 5.7 Family-level movement — checked, does not apply to this set

The project lead flagged that the 2020 revision which split *Lactobacillus* also merged
Leuconostocaceae into Lactobacillaceae, so family boundaries move too. No former Leuconostocaceae
genus — *Leuconostoc*, *Weissella*, *Oenococcus*, *Fructobacillus*, *Convivina* — appears
anywhere in the crosswalk, in any name class. The revision reaches this set only through the
*Lactobacillus* genus split, a within-family split, retained on three species:
*Lacticaseibacillus rhamnosus*, *Ligilactobacillus ruminis*, *Limosilactobacillus vaginalis*.
Four *Lactobacillus* priors are excluded as cross-family, including *Lactobacillus rogosae*,
whose current genus is *Lachnospira* (Lachnospiraceae) — a correction, not a split.

The bound is still evaluated on one version of the family boundaries. That version dependence is
real; it simply does not bite on this set.

### 5.8 Q19 measured: the cross-source union is free

eHOMD families come from the Family column of `results/ehomd/HOMD_taxon_table_v4.2.csv`. **13 of
the 14 disagreements in §3.4 are within-family** and survive the bound; the fourteenth,
*Bacteroidetes* oral taxon 274, is on a row with no NCBI family, so the bound cannot evaluate it.
Adding the eHOMD relation set **changes no count in any habitat** — oral is 140 with it and 140
without. The union costs nothing and removes the need to adjudicate 14 conflicts. That is a
measurement on this frame, not a guarantee about future frames.

### 5.9 Q20 measured, and the implication recorded

Dropping `genus:Enterobacter` and `genus:Streptococcus` **changes no count**: 76/17/140/28/4 both
with and without them. They are excluded at the point of use in `family_bound.py`, not deleted
from `habitat_panels/*.tsv`, so the panel files stay the record of what the profiler emitted.
Oral's species-at-cut count falls 158 → 157; the other four habitats are unchanged, because the
remaining three genus-level rows sit below the 0.25 cut.

**What the oral row implies, recorded beside the oral result as directed.** `genus:Streptococcus`
has oral prevalence **0.547258** — more than half of oral samples carry *Streptococcus* that the
profiler could not resolve to species. Those reads contribute no panel member. *Streptococcus* is
a large genus of closely related oral species, and oral is the one habitat that refuses. So the
oral neighbour sets measured here may **under-represent *Streptococcus* specifically**, and
oral's true situation is likely **worse than measured, not better**. This direction matters least
for the verdict, which already refuses, and most for the paper's honesty.

---

## 6. What this does and does not unblock

**Unblocked.** A3.1 extraction scoped to habitat panel members has what it needs: 485 of 488
labels carry an NCBI taxid resolved against the declared version, including the 38 retired names
that forward search could not reach. The three in §3.1 need a decision or a hand check first.

**Unblocked by §5.** Panel construction under D46 now has a derivable rule, a measured table, and
a per-claim audit. The two hand-named pairs are reproduced by derivation rather than by list.

**Still blocked, unchanged.** Q15's second error tolerance, which governs the estimator and the
adult-gut verdict. Nothing in §5 touches it.

**Needs the project lead.** `DECISIONS.md` is not agent-editable. §5 is measured and recorded but
not yet a numbered decision; drafted text is in `results/a3_2/decisions_draft_q18_q20.md`.

---

## 7. Provenance

| quantity | file | n |
| --- | --- | ---: |
| species labels | `habitat_panels/*.tsv`, 5 files | 488 unique |
| NCBI records | `results/a3_2/cache/tax_*.json` | 488 (485 with a record) |
| genus family records | `results/a3_2/genus_cache/genus_*.json` | 272 names (217 with a family) |
| per-claim family audit | `results/prior_genus_family_audit.tsv` | 292 synonym-class claims |
| eHOMD v4.2 mapping | `results/oral_ehomd_mapping.csv` | 133 of 222 oral labels |
| eHOMD families | `results/ehomd/HOMD_taxon_table_v4.2.csv`, Family column | 253 genera |
| panel counts §4 | cut 0.25, construction from `results/a1_5/panel_level2.py` | 113/35/158/37/6 species per habitat |
| panel counts §5 | same, Q20 rows excluded; `results/a3_2/family_bound_summary.json` | 113/35/157/37/6 species per habitat |
| D46's recorded table | `DECISIONS.md` D46; `STAGE_LOG.md` line 58 | — |
| the two hand-identified pairs | `results/taxonomy_version_checks.md` §4 | 2 |

Every panel count in §4 and §5 is a MEASUREMENT on the 488-label frame at the stated cut. None is
an INFERENCE about any other frame, and none is a coverage percentage. The §5.9 statement that
oral is likely worse than measured is an INFERENCE from an observed prevalence, and is labelled
as such there.
