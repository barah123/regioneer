# Is regioneer viable research?

Short answer: yes, but the viable study is not the one v1.0 describes. The comparative-methods
framing is the weak half and it is also the half driving the scope and power problems. The
resolvability framing is strong, novel and tractable, and it is already half-written into the
protocol as secondary material.

Caveat on what this rests on: your summary statistics in amendment 1 and one external
benchmark, not your raw data. The central claim below is falsifiable in about an hour (§4).

---

## 1. What your own evidence already says

Three numbers from the amendment, read together:

- Difficulty is **near-binary on shared haplotypes**: a 13-point swing between divergence
  strata, with the method gap ≤ 0.25 pp *in every stratum*.
- **Regret is tiny** (0.57–0.65 pp) while the **best-region hit rate is 37–44%**.
- **C_exact scores 90.3%** against 96.2% for the best method.

The stratum explains roughly fifty times what the method does. The honest reading is that
performance is governed almost entirely by **whether the target and its neighbour share an
identical observed amplicon**, and barely at all by how you compare sequences once you have
them.

That has a consequence the amendment approaches but does not state: if resolvability is what
determines the answer, then the core of the tool is **a string comparison over the reference
database**, not a learned or statistical comparison of methods. For each candidate assay you
ask whether the target's haplotype set and the neighbours' haplotype sets intersect. No model
is required, and a benchmark of models is answering a question that barely moves the user's
outcome.

This is not a negative result. It is the finding, and it is more useful than the one the
protocol was designed to produce.

## 2. The study that follows from it

**Question.** Given a target, a declared neighbour panel, and the reference data as it
actually exists, what is the probability that a given assay resolves them — and when should
the tool refuse to answer?

The deterministic collision calculation is the easy part. Four things make it a genuine
statistical problem, and together they are the contribution:

1. **Reference incompleteness.** A collision not observed is not a collision absent. If the
   target has 3 sequenced genomes and a neighbour has 500, observed haplotype diversity is a
   badly biased sample of true diversity. Turning that into a calibrated probability that an
   unobserved target haplotype collides — a coverage/rarefaction treatment of haplotype
   discovery — is the hard, novel, and genuinely useful piece. Nothing in the field does this
   properly, and it is what converts "V4 looks fine for your pair" into a defensible claim.
2. **Sequencing error.** Two haplotypes differing by one or two positions are distinguishable
   in principle and often not in practice. Resolvability needs an explicit error-and-depth
   criterion, not an exact-match test.
3. **Intragenomic copy variation.** The target's sequence is a set, not a point. Collision
   between sets is not the same question as collision between sequences, and v1.0 already
   carries the machinery for this (§6.4, §7.2, §11.1).
4. **Amplification failure.** H4 enters here, and note it affects the *assay* ranking, not the
   *method* ranking — every method consumes the same observed sequence and every method is
   charged equally for a failed product. This is another reason the method contrast is the
   weak arm.

**Why this reframing is worth taking seriously: it dissolves the power problem.** The §14
crisis — 100 blocks, or 270 once SD uncertainty is honest — exists because the estimand is a
*mean difference between methods across blocks*. If the deliverable is a per-panel
resolvability probability with its own uncertainty, blocks stop being replicates to be
averaged and become test cases for **calibration**. The evaluation becomes a calibration
curve: predicted resolution probability against observed resolution, across panels. That is
both a more honest deliverable and far cheaper — 20–40 blocks gives a usable calibration
assessment, which is within the §7.1 curation target you already have.

It also makes the low-haplotype blocks that fail §7.2 eligibility into *data* rather than
exclusions, which resolves the conflict with §7.1's requirement to include intrinsically
ambiguous panels.

## 3. Honest risks

- **Novelty.** "Which hypervariable region best separates genus X" is a crowded twenty-year
  literature, and Qscore already occupies the configuration-recommendation space. The
  differentiator is target-conditioned resolvability *with calibrated uncertainty and
  abstention*. That must be the headline claim, not a feature in the discussion. If the paper
  reads as another region-comparison, it will be reviewed as one.
- **It is a database statement, not a biological one.** Every output is conditional on a GTDB
  or SILVA snapshot. §15 flags this; it belongs in the abstract, not the limitations, and it
  permanently caps claim strength.
- **Validation.** Without mock-community or isolate data, this is an in-silico tool. §12.3
  Tier 3 is where credibility comes from and is the first thing that gets cut under schedule
  pressure. At minimum, secure Tier 2 (existing mock communities with primer metadata) before
  committing — it is public data and it is the difference between a tool and a proposal.
- **Audience.** Researchers designing a targeted assay for one species complex are a modest
  audience. The larger one is people asking "can V4 separate these two organisms" as a
  one-off. Build for the second — a lookup that answers arbitrary pairs with an uncertainty
  flag gets used; a benchmark does not.
- **Negative-result temperament.** If the finding is "assay choice rarely matters, and when it
  does you can compute it directly," that is a resource-and-methods paper rather than a
  methods-comparison paper. Worth deciding now whether that outcome is acceptable, because it
  is the most likely one.

## 4. The check that decides this, and it is an afternoon

On the gLM outputs you already have: regress per-block accuracy on the **fraction of target
genomes sharing an observed sequence with any declared neighbour**, and compare the variance
explained against the variance explained by method identity.

- If collision fraction dominates — which the 13-point stratum swing against a ≤ 0.25 pp
  method gap predicts — the reframing above is correct, the method-contrast arm can be
  demoted to a reference arm, and the block-count crisis evaporates.
- If method identity explains a material share once collisions are conditioned on, the
  comparative framing survives and §14's hundred-plus blocks are genuinely needed.

Either way it is one regression on deposited results, and it settles the single most
consequential design question in front of you. Run it before the curation scope is fixed.

## 5. Kill criteria worth writing down now

Protocols rarely say what would stop them. Three that follow from the above:

1. If the resolvability calculation cannot be made to beat its own naive version — i.e. if
   calibrated probability of resolution is no better than the raw exact-collision indicator on
   held-out panels — there is no statistical contribution and the result is a database query,
   publishable as a resource note at most.
2. If no independent empirical tier (mock community or isolate reads) can be secured, cap the
   claim at in-silico and do not run the prospective lab arm on its own.
3. If fewer than ~20 blocks survive curation with both adequate haplotype diversity and
   adequate reference support, report case studies under §7.1's own instruction and do not
   attempt a population claim.

## 6. Verdict

Viable, with the centre of gravity moved. Keep: the leakage architecture (§9), the ambiguity
ceiling (§11.3, fold-matched), the assay-not-region insistence (§5), abstention (§15). Demote:
the method bake-off, to a single reference arm. Promote: resolvability under reference
incompleteness, which is the real open problem and the thing a user actually wants answered.

The protocol's own §18 anticipated the branch you are on — *"if classical methods win: publish
the benchmark and deploy the simpler method."* The evidence says take it, and that the simpler
method is more interesting than it sounds.
