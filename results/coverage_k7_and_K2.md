# Coverage at the declared panel size, and K2 per habitat

**Date:** 24 November 2026. **Supersedes** the panel figures in `results/coverage_by_frame.md`
section 5, which were computed before a panel size was declared.
**Parameters declared before this ran:** D37 (k = 7), D38 (taxonomy and prevalence only),
D39 (five in-scope habitats, K2 per habitat).
**Output:** `results/coverage_by_panel_size.csv`.

## Coverage against panel size

Fraction of panels in which every member reaches depth 12, deposit tier.

| habitat | k=3 | k=5 | **k=7** | k=10 | k=15 | k=20 | uncapped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| vaginal | 100.0% | 100.0% | **100.0%** | 100.0% | 100.0% | 100.0% | 100.0% |
| infant gut | 76.5% | 76.5% | **76.5%** | 76.5% | 76.5% | 76.5% | 76.5% |
| skin | 57.1% | 57.1% | **57.1%** | 57.1% | 57.1% | 57.1% | 57.1% |
| adult gut | 40.5% | 40.5% | **40.5%** | 27.0% | 27.0% | 27.0% | 27.0% |
| oral | 22.6% | 14.6% | **14.6%** | 7.3% | 6.6% | 6.6% | 6.6% |

## K2 at 30%, per habitat (D39)

| habitat | panels | median neighbours | coverage at k=7 | K2 |
| --- | ---: | ---: | ---: | --- |
| vaginal | 4 | 3 | 100.0% | service |
| infant gut | 17 | 3 | 76.5% | service |
| skin | 28 | 4 | 57.1% | service |
| adult gut | 74 | 2 | 40.5% | service |
| **oral** | 137 | 6 | **14.6%** | **fires — refuse by default** |

**Four of five habitats clear the threshold. Oral does not.**

## Two corrections to how this was reasoned about

**The panel-size effect was real and it changed a verdict.** Adult gut moves from 27.0%
uncapped to 40.5% at k = 7, crossing the threshold. Declaring k before recomputing was the
right order and the earlier sequence was wrong.

**But the 112-neighbour figure belonged to a different construction.** It came from D34's
rule as written, where every target took the whole habitat as neighbours. The congener figures
previously reported already had median 2 to 6 neighbours, so they were not inflated to 112.
The curve above shows why most rows are flat: for vaginal, infant gut, skin and adult gut the
median panel is smaller than 7, so the cap does not bind. It bites only on oral, where the
median is 6 and the tail is longer.

## The habitat that fires is a clinical niche

D39 requires naming which habitat sits at the bottom, because the interpretation depends on it.
**It is oral.** Not soil, not an environmental niche where thin reference data would be
expected and explicable. Dental and periodontal work is exactly where species-level 16S
identification is used clinically. This is the less comfortable of the two possible answers.

Why oral is hardest, from the data already collected:

- **158 species pass the prevalence cut**, more than any other habitat.
- **Median 6 congeners per target**, the most of any habitat, because the mouth carries large
  same-genus groups — *Streptococcus*, *Actinomyces*, *Prevotella*, *Veillonella*.
- **26.6% of its species carry no formal name**, the highest share, and unnamed species have a
  median of 0 complete genomes.
- **Median 1 complete genome per species**, against 25 for infant gut.

More congeners means a longer chain to clear, and thinner references per link.

## What follows

Regioneer ships as a service in adult gut, infant gut, skin and vaginal, and refuses by
default in oral. The refusal is not a caveat appended to an answer; D39 requires it be the
default behaviour in that habitat.

The oral result is a finding in its own right and sits alongside the central claim rather than
against it: region advice does not transport across habitats, and neither does the reference
coverage needed to give it.
