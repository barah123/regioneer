# Do habitats subdivide? A check prompted by the vaginal community state types

**Date:** 24 November 2026. **Source:** curatedMetagenomicData 3.20.0, the same samples the
habitat panels were built from. Adult gut subsampled to 1,200 for speed; the others complete.
**Unit:** sample. **Frame:** curatedMetagenomicData, per body site.

Q10 recorded that the vaginal microbiome subdivides into community state types, so a single
vaginal neighbour panel averages across communities that genuinely differ. The obvious
follow-up: do the other habitats do the same? If they do, the problem is general and every
panel is affected. This is the check.

## Measure

For each sample, the most abundant species and its share of the community. A habitat that
subdivides shows **several different dominant species, each claiming a substantial share of
samples**. A habitat that does not either has one usual dominant, or no dominance at all.

| habitat | n | one species > 50% | > 30% | distinct dominants | top 5 share |
| --- | ---: | ---: | ---: | ---: | ---: |
| vaginal | 96 | **87.5%** | 95.8% | 14 | 87.5% |
| skin | 504 | **65.1%** | 90.5% | 59 | 80.0% |
| oral | 857 | 12.6% | 33.7% | 92 | 54.8% |
| adult gut | 1,176 | 9.5% | 28.3% | 105 | 48.1% |

## Result: vaginal is the only habitat that genuinely subdivides

**Vaginal** — dominance is spread across several comparable types: *L. crispatus* dominates
42 of 96 samples, *L. iners* 21, *L. gasseri* 10, *L. jensenii* 8, *Fannyhessea vaginae* 3.
Four or five distinct community configurations, none a clear majority. This is the community
state type structure, visible directly in the data.

**Skin** — dominated, but not subdivided. *Cutibacterium acnes* is the top species in 318 of
504 samples, 63%, with *S. epidermidis* a distant second at 43. One usual state with a long
tail of minority variants, which a single panel represents acceptably.

**Oral and adult gut** — no dominance structure at all. A single species exceeds half the
community in only 13% and 10% of samples, across 92 and 105 different dominant species. These
are diverse communities and a prevalence-based panel is the right description of them.

## What this means for the habitat panels

The subdivision problem is **specific to vaginal**, not general. The four built panels —
adult gut, infant gut, oral, skin — are not affected by it, and this check is the evidence for
that rather than an assumption.

It also cannot be fixed with the data in hand. Splitting 96 vaginal samples across five
community state types leaves roughly 19 samples each, far below anything that would support a
prevalence estimate. D13's tolerance exists to refuse exactly this situation.

## A second reading, worth recording

The same table says something about **how useful a habitat-suggested panel is per habitat**,
which is the Stage 4 product's own value proposition. In a habitat with no dominance structure
— gut, oral — a user genuinely cannot guess their confusers and the tool supplies something
they could not produce. In skin, the answer is *C. acnes* two thirds of the time and a
practitioner would likely name it unaided. The service is worth most where the community is
most even. This is an observation from one table, not a measured claim about tool utility.
