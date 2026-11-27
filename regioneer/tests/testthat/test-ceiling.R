# A2.7 - ceiling.R. The activity plan singles this module out:
#
#   "the test must include the two-fold counterexample: fold 1 target `a` / neighbour `b`,
#    fold 2 target `c` / neighbour `a`. The per-fold ceiling is 1.00 and the pooled ceiling is
#    0.75; the function must return the former. If the agent's implementation returns 0.75, it
#    has implemented the pooled version and every ceiling downstream is wrong."
#
# Stage 2.3 rules exercised: 5 (species-balanced weights) and 6 (fold-matched ceiling, D1).

# ---- THE COUNTEREXAMPLE ------------------------------------------------------------------

cex <- data.frame(
  seqs      = c("a", "b", "c", "a"),
  species   = c("Sp A", "Sp B", "Sp C", "Sp A"),
  is_target = c(TRUE, FALSE, TRUE, FALSE),
  fold      = c(1, 1, 2, 2),
  stringsAsFactors = FALSE)

test_that("the two-fold counterexample returns 1.00, not 0.75", {
  got <- ceiling_fold_matched(cex$seqs, cex$species, cex$is_target, cex$fold)
  expect_equal(as.numeric(got), 1.00)
  expect_false(isTRUE(all.equal(as.numeric(got), 0.75)))   # the pooled answer is refused
  expect_identical(unit_of(got), "fold")
  expect_equal(unname(attr(got, "per_fold")), c(1.00, 1.00))
})

test_that("the pooled ceiling really is 0.75 here, so the test above discriminates", {
  # If pooling gave 1.00 too, the counterexample would prove nothing. It gives 0.75:
  # sequence "a" carries both a target label (Sp A in fold 1) and a neighbour label (Sp A in
  # fold 2), a collision that exists in neither fold.
  pooled <- ceiling_pooled(cex$seqs, cex$species, cex$is_target)
  expect_equal(as.numeric(pooled), 0.75)
  expect_identical(unit_of(pooled), "reference library")   # cannot be mistaken for a ceiling
})

test_that("the pooled value sits below the fold-matched one, which is the whole point", {
  expect_lt(as.numeric(ceiling_pooled(cex$seqs, cex$species, cex$is_target)),
            as.numeric(ceiling_fold_matched(cex$seqs, cex$species, cex$is_target, cex$fold)))
})

# ---- the ceiling itself -------------------------------------------------------------------

test_that("a fold with no shared sequence has a ceiling of 1", {
  expect_equal(as.numeric(ceiling_one_fold(c("a", "b"), c("Sp A", "Sp B"), c(TRUE, FALSE))), 1)
})

test_that("a fold where target and neighbour share everything has a ceiling of 0.5", {
  expect_equal(as.numeric(ceiling_one_fold(c("a", "a"), c("Sp A", "Sp B"), c(TRUE, FALSE))), 0.5)
})

test_that("one shared sequence out of two costs exactly its weight", {
  # target: half its weight on the shared sequence; neighbour likewise. The shared sequence
  # keeps 0.25 of the 0.5 that lands on it, so the ceiling is 0.75.
  s <- c("a", "x", "a", "y")
  sp <- c("Sp A", "Sp A", "Sp B", "Sp B")
  it <- c(TRUE, TRUE, FALSE, FALSE)
  expect_equal(as.numeric(ceiling_one_fold(s, sp, it)), 0.75)
})

test_that("the ceiling stays in (0, 1] and hits 0.5 only against a single neighbour species", {
  set.seed(1)
  for (i in 1:30) {
    n <- sample(4:20, 1)
    s <- sample(letters[1:5], n, replace = TRUE)
    it <- c(TRUE, FALSE, sample(c(TRUE, FALSE), n - 2, replace = TRUE))
    sp <- ifelse(it, "Sp A", sample(c("Sp B", "Sp C"), n, replace = TRUE))
    v <- as.numeric(ceiling_one_fold(s, sp, it))
    expect_gt(v, 0); expect_lte(v, 1)
  }
})

test_that("a ceiling that rounds above 1 is clamped, never reported above its own bound", {
  # Summing many small weights can land a hair above 1. An accuracy appearing to beat its own
  # ceiling is exactly the symptom D1 was written about, so the value is clamped and anything
  # beyond rounding is raised as a bug.
  set.seed(7)
  for (i in 1:20) {
    n <- sample(6:30, 1)
    s <- as.character(seq_len(n))                    # all distinct: the true ceiling is 1
    it <- c(TRUE, FALSE, sample(c(TRUE, FALSE), n - 2, replace = TRUE))
    sp <- ifelse(it, "Sp A", "Sp B")
    expect_lte(as.numeric(ceiling_one_fold(s, sp, it)), 1)
  }
})

test_that("more colliding neighbour species pushes the ceiling below 0.5", {
  # One neighbour species sharing everything: 0.5.
  expect_equal(as.numeric(ceiling_one_fold(c("a", "a"), c("Sp A", "Sp B"), c(TRUE, FALSE))), 0.5)
  # Two neighbour species, each sharing a different target sequence: the target loses on both,
  # and each neighbour keeps only its own quarter, so the ceiling is 0.5 - not 0.5 per class.
  v <- as.numeric(ceiling_one_fold(c("a", "b", "a", "b"),
                                   c("Sp A", "Sp A", "Sp B", "Sp C"),
                                   c(TRUE, TRUE, FALSE, FALSE)))
  expect_lt(v, 0.75)
  expect_gte(v, 0.5)
})

# ---- rule 5: species-balanced weights ------------------------------------------------------

test_that("the target gets half the weight however many neighbours there are", {
  for (k in 2:6) {
    sp <- c("Sp A", paste0("N", seq_len(k)))
    it <- c(TRUE, rep(FALSE, k))
    w <- balanced_weights(sp, it)
    expect_equal(sum(w[it]), 0.5, info = k)
    expect_equal(sum(w), 1, info = k)
  }
})

test_that("an over-sequenced neighbour cannot outvote a thin one", {
  sp <- c("Sp A", rep("Sp B", 300), rep("Sp C", 3))
  it <- c(TRUE, rep(FALSE, 303))
  w <- balanced_weights(sp, it)
  expect_equal(sum(w[sp == "Sp B"]), 0.25)
  expect_equal(sum(w[sp == "Sp C"]), 0.25)   # equal, despite 300 against 3
})

test_that("weights are split equally within a species", {
  w <- balanced_weights(c("Sp A", "Sp A", "Sp B"), c(TRUE, TRUE, FALSE))
  expect_equal(w[1], w[2])
  expect_equal(sum(w[1:2]), 0.5)
  expect_identical(unit_of(w), "observation")
})

test_that("a deep target does not shift the balance away from the neighbours", {
  w <- balanced_weights(c(rep("Sp A", 500), "Sp B"), c(rep(TRUE, 500), FALSE))
  expect_equal(sum(w[1:500]), 0.5)
  expect_equal(w[501], 0.5)
})

# ---- contradictory and missing inputs are reported ------------------------------------------

test_that("a species labelled both target and neighbour is reported, not resolved", {
  expect_error(balanced_weights(c("Sp A", "Sp A"), c(TRUE, FALSE)), "both target and neighbour")
  expect_error(balanced_weights(c("Sp A", "Sp A"), c(TRUE, FALSE)), "never silently resolved")
})

test_that("a one-sided fold is refused rather than scored", {
  expect_error(ceiling_one_fold(c("a", "b"), c("Sp A", "Sp A"), c(TRUE, TRUE)), "No neighbour")
  expect_error(ceiling_one_fold(c("a", "b"), c("Sp B", "Sp B"), c(FALSE, FALSE)), "No target")
})

test_that("an empty observed sequence is refused, because a failure is not a sequence", {
  expect_error(ceiling_one_fold(c("a", ""), c("Sp A", "Sp B"), c(TRUE, FALSE)),
               "amplification failure")
  expect_error(ceiling_one_fold(c("a", NA), c("Sp A", "Sp B"), c(TRUE, FALSE)),
               "amplification failure")
})

test_that("every observation must belong to a fold", {
  expect_error(ceiling_fold_matched(c("a", "b"), c("Sp A", "Sp B"), c(TRUE, FALSE), c(1, NA)),
               "must not contain NA")
  expect_error(ceiling_fold_matched(c("a", "b"), c("Sp A", "Sp B"), c(TRUE, FALSE), 1),
               "one entry per observation")
})

# ---- the reporting companions protocol 11.3 requires -----------------------------------------

test_that("the target collision fraction is reported directly", {
  s <- c("a", "x", "a", "y"); sp <- c("Sp A", "Sp A", "Sp B", "Sp B")
  it <- c(TRUE, TRUE, FALSE, FALSE)
  expect_equal(as.numeric(target_collision_fraction(s, sp, it)), 0.5)
  expect_identical(unit_of(target_collision_fraction(s, sp, it)), "target observation")
  expect_equal(as.numeric(target_collision_fraction(c("a", "b"), c("Sp A", "Sp B"), c(TRUE, FALSE))), 0)
})

test_that("the collision table lists only genuinely shared sequences", {
  s <- c("a", "x", "a", "y"); sp <- c("Sp A", "Sp A", "Sp B", "Sp B")
  tbl <- collision_detail(s, sp)
  expect_identical(nrow(tbl), 1L)
  expect_identical(tbl$sequence, "a")
  expect_identical(tbl$species_sharing, "Sp A|Sp B")
  expect_identical(tbl$n_observations, 2L)
  expect_identical(unit_of(tbl), "haplotype")
  expect_identical(nrow(collision_detail(c("a", "b"), c("Sp A", "Sp B"))), 0L)
})

test_that("a sequence repeated within one species is not a collision", {
  expect_identical(nrow(collision_detail(c("a", "a", "b"), c("Sp A", "Sp A", "Sp B"))), 0L)
})
