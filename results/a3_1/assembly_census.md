# A3.1 step 1 — how many genome assemblies exist for each panel species

**Run date:** 24 November 2026. **Script:** `results/a3_1/census_assemblies.py`.
**Table:** `results/a3_1/assembly_census.tsv`. **Per-species records:**
`results/a3_1/census/census_<taxid>.json`, 483 files.
**Source:** NCBI Datasets v2 `genome/taxon/<taxid>/dataset_report`, `filters.assembly_source=refseq`,
`total_count` only. Same declared reference source as D44's NCBI version, reached by the endpoint
that reports counts.

This counts. It downloads nothing and writes no manifest. Its purpose is to make the size of the
Stage 3 manifest a measurement rather than an assumption, and to establish whether a per-species
cap is needed — which is a sample-size decision and therefore not mine.

**Keyed on taxid, not on name**, per the project lead's direction. Taxids come from
`results/taxonomy_crosswalk.tsv`, resolved against D44's declared NCBI version retrieved
24 November 2026.

---

## Coverage of the frame

488 rows in the crosswalk. 485 carry a taxid. The three without:

| label | habitats | why |
| --- | --- | --- |
| `genus:Enterobacter` | infant_gut | genus-level row, excluded by the draft D55 |
| `genus:Streptococcus` | adult_gut; oral; skin | genus-level row, excluded by the draft D55 |
| *Ruminococcus bicirculans* | adult_gut; infant_gut | no NCBI taxid resolved; already recorded in the crosswalk |

**485 labels resolve to 483 distinct taxids.** Two pairs collapse — see below.

---

## The counts

Unit of analysis: **one species, identified by taxid**. Frame: the 483 distinct taxids behind the
488 habitat panel labels at the 0.25 prevalence cut. n = 483 for every figure.

| level | species at 0 | median | 75th pct | 90th pct | max | total assemblies |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| complete genome | 174 | 1 | 6 | 28 | 5,597 | 17,596 |
| complete or chromosome | 165 | 2 | 6 | 31 | 6,070 | 19,320 |
| any assembly level | 46 | 23 | 79 | 239 | 54,663 | 169,727 |

No record carries an error. Monotonicity holds on all 483: complete ≤ complete-or-chromosome ≤
any level.

**The distribution is extremely skewed.** The ten largest species hold 8,282 of the 17,596
complete genomes — 47% — led by *Escherichia coli* at 5,597, *Klebsiella pneumoniae* at 3,913
and *Staphylococcus aureus* at 2,125. The median species has one. 174 have none.

**This is why a per-species cap is a real question and not a formality.** An uncapped manifest at
complete-genome level is 17,596 assemblies, of which one species supplies nearly a third. A1.7
used `MAX_PER_SPECIES = 40` for 16S copy extraction. Whether Stage 3 inherits that figure, uses
another, or caps at a different level is a sample-size decision. It is recorded in
`OPEN_QUESTIONS.md` rather than chosen here.

---

## Species clearing the genome tier

D43's genome tier is ≥7 complete genomes. On this frame:

| | n | ≥7 complete | ≥7 complete or chromosome | 0 at any level |
| --- | ---: | ---: | ---: | ---: |
| adult_gut | 203 | 51 | 54 | 34 |
| infant_gut | 96 | 53 | 55 | 2 |
| oral | 221 | 26 | 27 | 12 |
| skin | 110 | 46 | 48 | 0 |
| vaginal (provisional) | 14 | 8 | 8 | 1 |
| all distinct species | 483 | 108 | 114 | 46 |

A label can appear in more than one habitat, so the habitat rows sum to more than 483.

**These are not D43's numbers and do not replace them.** D43's matrix is *panel* coverage at
k = 7 under D41's ceiling convention, computed on the pre-D53 panel set; the unit there is a
panel, not a species, and a panel clears only on a rule about its members. The table above is a
species-level count on the D53 family-bound frame, from taxid-keyed queries. Three things differ
at once — unit, frame, and query route — so the two tables answer different questions and
neither supersedes the other. **Nothing here is evidence that D43's figures are wrong, and
nothing here should be quoted in their place.**

One small corroboration, stated for what it is. 19 of the 94 species in
`results/genome_counts_by_species.csv` (the A1.0 set, queried by name on 18 November 2026) also
appear in this census. The complete-genome count agrees exactly on all 19. That is consistent
with the name route and the taxid route giving the same answer where both resolve; it says
nothing about the other 75.

---

## Two panel labels that collapse onto one taxid

485 labels, 483 taxids. Both collisions are inside a single habitat, which means in each case the
two labels are each other's congener in the panel while sharing one reference set.

| labels | taxid | NCBI name | habitat |
| --- | ---: | --- | --- |
| `Adlercreutzia equolifaciens`, `Adlercreutzia equolifaciens_1` | 446660 | *Adlercreutzia equolifaciens* | adult_gut |
| `Micrococcus aloeverae`, `Micrococcus luteus` | 1270 | *Micrococcus luteus* | skin |

The first is MetaPhlAn's SGB suffix: two clades the profiler distinguishes that NCBI treats as
one species. The second is a reclassification — the name *Micrococcus aloeverae* resolves to
taxid 1270 under D44's declared NCBI version, retrieved 24 November 2026.

**Why this matters and why I have not acted on it.** The reference layer is keyed on taxid, so
each pair would draw identical sequence sets. A resolvability question posed between two labels
backed by the same reference sequences cannot be answered by any amount of reference data. That
is a panel-membership question — merge, drop one, or keep both and let the engine refuse — and
panel membership is not mine to change. Recorded in `OPEN_QUESTIONS.md`.

---

## A defect found and repaired in this run

The first pass recorded **`complete_or_chromosome` = 0 for all 483 species**. That was wrong, and
it was wrong in the worst available way: a rejected query recorded as a measurement of none.

Two coding errors compounded. The level filter was sent as a comma-joined list,
`filters.assembly_level=complete_genome,chromosome`, which the endpoint rejects with HTTP 400 —
it requires the parameter repeated. The rejection came back in a field named `error`, while the
code tested only `errors`. `int(d.get("total_count") or 0)` then turned the unanswered request
into a zero.

Both are fixed in `census_assemblies.py`, which now distinguishes three cases: an error body
under either key, a genuine zero (the endpoint returns `{}`), and an unexplained answer, which is
recorded as an error rather than coerced. The field was recounted over all 483 records; the wrong
value is kept under `superseded` in each JSON rather than erased.

The repaired column changes the picture modestly — 165 species at zero rather than 174, and 114
clearing 7 rather than 108 — which is exactly why the silent zero was worth catching. Had it
stood, the complete-or-chromosome tier would have read as empty everywhere.
