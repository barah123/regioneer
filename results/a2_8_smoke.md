# A2.8 — end-to-end run of the engine on real data

**Date:** 23 November 2026. **Script:** `results/a2_8_smoke.R`.
**Output:** `results/a2_8_smoke_streptomyces.csv`.
**Purpose:** a working check that the engine runs end to end on real sequences. **Not a
result.** Under D17 these blocks are development-only and may never enter Regioneer's
evaluation set, and under D19 nothing here may be quoted as a rate.

## What was run

The `streptomyces` panel: target *Streptomyces griseus* against four declared neighbours, built
from the 16S copies A1.7 collected from complete RefSeq genomes. 210 copies, 34 genomes, 34
isolate groups, 5 species. Three assays, 2 mismatches permitted per primer.

| member | isolate groups |
| --- | ---: |
| *S. griseus* (target) | 5 |
| *S. albus* | 4 |
| *S. coelicolor* | 6 |
| *S. lividans* | 9 |
| *S. venezuelae* | 10 |

`min_depth` is 4, set by *S. albus*, a neighbour rather than the target.

## Result

| assay | ceiling | min_depth | observations | amplified | failed | collisions |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| V4 515F–806R | 1.0000 | 4 | 210 | 209 | 1 | 0 |
| V1–V3 27F–534R | 1.0000 | 4 | 210 | 209 | 1 | 0 |
| V3–V4 341F–806R | 1.0000 | 4 | 210 | 210 | 0 | 0 |

Tie-set at D8's 0.01 tolerance: all three assays. No verdict is assigned, because assigning one
needs the frozen abstention rule and D29 defers that freeze to the end of Stage 6.

`min_depth` is present on every row, as Stage 2.3 rule 8 requires.

## What the run exercised

Every module in sequence: the reference store, the primer primitives, in-silico PCR on both
strands with degenerate primers, haplotype copy sets, the collision table with species-balanced
weights, the ambiguity ceiling, and the tie-set. Runtime 75 seconds for 210 copies against 3
assays.

## Two observations, neither a result

**A ceiling of 1.0 at every assay is plausible here and is not evidence that these species are
easy.** These are complete genomes, which are deposited preferentially for well separated and
well studied organisms, and the panel has only 4 to 10 isolate groups per member. A ceiling of
1.0 says no two members shared an identical amplicon *among the sequences observed*, which is
exactly the quantity A1.3 and A1.4 showed to be optimistic at low depth.

**One copy failed to amplify at two of the three assays**, and is reported as a failure code
rather than dropped. That is Stage 2.3 rule 1 behaving as intended on real data.

## A defect this run caught that the unit tests did not

The print method produced an empty verdict line when no verdict had been assigned, because it
counted a table of all-`NA` values. Unit tests had only ever printed tables with verdicts
already set. The method now reports "not yet assigned" with a count and names the reason, and
two tests were added to cover it.
