# A2.8 - resolve.R, the engine call. Stage 2.3 rule 8 is the hard requirement: min_depth is
# recorded on EVERY output row, including rows where the assay failed outright. D8 governs the
# output form: a tie-set plus an abstention flag, never a rank.

F_P <- "ACGTACGTAC"; R_P <- "TTGCATTGCA"

mk_template <- function(insert) paste0("AAAAA", F_P, insert, reverse_complement(R_P), "TTTTT")

mk_store <- function(species, genome, isolate_group, insert) {
  reference_store(data.frame(
    species = species, isolate_group = isolate_group, genome = genome,
    seq = vapply(insert, mk_template, character(1), USE.NAMES = FALSE),
    coords = "1-60", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-23", sequence_checksum = "x", taxonomy_version = "v1",
    stringsAsFactors = FALSE))
}

A_WORKS <- assay("works", F_P, R_P, read_layout = "SE", read_length = 500L,
                 min_merge_overlap = 0L)
A_FAILS <- assay("fails", "GGGGGGGGGG", "CCCCCCCCCC", read_layout = "SE",
                 read_length = 500L, min_merge_overlap = 0L)

distinct_store <- function() mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"),
                                      c("AAAACCCCGGGGTTTT", "TTTTGGGGCCCCAAAA"))
colliding_store <- function() mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"),
                                       c("AAAACCCCGGGGTTTT", "AAAACCCCGGGGTTTT"))

# ---- rule 8: min_depth on every row ---------------------------------------------------------

test_that("min_depth appears on every row, including rows where the assay failed", {
  res <- resolve(panel("T", "N1"), list(A_WORKS, A_FAILS), distinct_store())
  expect_identical(nrow(res), 2L)
  expect_false(anyNA(res$min_depth))                 # the hard requirement
  expect_false(anyNA(res$mean_depth))
  failed <- res[res$assay == "fails", ]
  expect_identical(failed$verdict, "insufficient_evidence")
  expect_true(is.na(failed$ceiling))                 # no ceiling, but min_depth is still there
  expect_identical(failed$min_depth, 1L)
})

test_that("min_depth is the panel's worst member, counting the target", {
  st <- mk_store(c("T", "N1", "N1", "N1"), paste0("G", 1:4),
                 c("T|S1", "N1|S1", "N1|S2", "N1|S3"),
                 c("AAAACCCC", "CCCCGGGG", "GGGGTTTT", "TTTTAAAA"))
  pd <- panel_depth(panel("T", "N1"), st)
  expect_identical(pd[pd$species == "T", ]$isolate_depth, 1L)
  expect_identical(pd[pd$species == "N1", ]$isolate_depth, 3L)
  res <- resolve(panel("T", "N1"), list(A_WORKS), st)
  expect_identical(res$min_depth, 1L)                # the thin TARGET sets it
  expect_equal(res$mean_depth, 2)
})

test_that("a thin neighbour sets min_depth even when the target is deep", {
  st <- mk_store(c("T", "T", "T", "N1"), paste0("G", 1:4),
                 c("T|S1", "T|S2", "T|S3", "N1|S1"),
                 c("AAAACCCC", "CCCCGGGG", "GGGGTTTT", "TTTTAAAA"))
  expect_identical(resolve(panel("T", "N1"), list(A_WORKS), st)$min_depth, 1L)
})

test_that("the two depths the refusal rule keys on are reported separately", {
  # min_depth = 1 in both halves below, but D49's rule treats a thin target and a thin
  # neighbour differently, so collapsing them to one number loses what the rule needs.
  thin_target <- mk_store(c("T", "N1", "N1", "N1"), paste0("G", 1:4),
                          c("T|S1", "N1|S1", "N1|S2", "N1|S3"),
                          c("AAAACCCC", "CCCCGGGG", "GGGGTTTT", "TTTTAAAA"))
  r1 <- resolve(panel("T", "N1"), list(A_WORKS, A_FAILS), thin_target)
  expect_identical(unique(r1$min_depth), 1L)
  expect_identical(unique(r1$target_depth), 1L)
  expect_identical(unique(r1$neighbour_depth), 3L)

  thin_neighbour <- mk_store(c("T", "T", "T", "N1"), paste0("G", 1:4),
                             c("T|S1", "T|S2", "T|S3", "N1|S1"),
                             c("AAAACCCC", "CCCCGGGG", "GGGGTTTT", "TTTTAAAA"))
  r2 <- resolve(panel("T", "N1"), list(A_WORKS, A_FAILS), thin_neighbour)
  expect_identical(unique(r2$min_depth), 1L)
  expect_identical(unique(r2$target_depth), 3L)
  expect_identical(unique(r2$neighbour_depth), 1L)

  # and like min_depth they are on failed rows too, not just rows that produced a ceiling
  expect_false(anyNA(r1$target_depth))
  expect_false(anyNA(r2$neighbour_depth))
})

test_that("the thinnest neighbour sets neighbour_depth, not their mean", {
  st <- mk_store(c("T", "N1", "N1", "N2"), paste0("G", 1:4),
                 c("T|S1", "N1|S1", "N1|S2", "N2|S1"),
                 c("AAAACCCC", "CCCCGGGG", "GGGGTTTT", "TTTTAAAA"))
  res <- resolve(panel("T", c("N1", "N2")), list(A_WORKS), st)
  expect_identical(res$neighbour_depth, 1L)          # N2 at 1, not the mean of 2 and 1
})

test_that("a declared member absent from the store is depth 0, not missing", {
  pd <- panel_depth(panel("T", c("N1", "GHOST")), distinct_store())
  expect_identical(pd[pd$species == "GHOST", ]$isolate_depth, 0L)
  expect_identical(min(pd$isolate_depth), 0L)
})

# ---- the ceiling the engine reports ---------------------------------------------------------

test_that("distinct organisms give a ceiling of 1 and no collisions", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), distinct_store())
  expect_equal(res$ceiling, 1)
  expect_equal(res$collision_fraction, 0)
  expect_identical(res$n_colliding_haplotypes, 0L)
})

test_that("identical organisms give a ceiling of 0.5 and a full collision", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), colliding_store())
  expect_equal(res$ceiling, 0.5)
  expect_equal(res$collision_fraction, 1)
  expect_identical(res$n_colliding_haplotypes, 1L)
})

test_that("amplification failures are counted, not dropped", {
  res <- resolve(panel("T", "N1"), list(A_FAILS), distinct_store())
  expect_identical(res$n_observations, 2L)
  expect_identical(res$n_amplified, 0L)
  expect_identical(res$n_failed, 2L)
  expect_match(res$basis, "no usable product")
})

test_that("the output is a resolvability table with its unit and a legal verdict", {
  res <- resolve(panel("T", "N1"), list(A_WORKS, A_FAILS), distinct_store())
  expect_identical(unit_of(res), "panel-assay")
  expect_true(all(res$verdict %in% c(verdicts(), NA)))
})

test_that("a lower bound is attached when supplied and left NA when not", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), distinct_store())
  expect_true(is.na(res$lower))                       # no bound claimed
  res2 <- resolve(panel("T", "N1"), list(A_WORKS), distinct_store(),
                  lower_bound = function(d) 0.9)
  expect_equal(res2$lower, 0.9)
})

# ---- D8: a tie-set, never a rank -------------------------------------------------------------

test_that("the tie tolerance has no default, because it is a threshold", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), distinct_store())
  expect_error(tie_set(res), "required")
  expect_error(tie_set(res), "traces to a numbered decision")
  expect_error(recommend(panel("T", "N1"), list(A_WORKS), distinct_store()), "required")
})

test_that("assays within the tolerance all join the tie-set", {
  res <- resolvability(data.frame(
    panel = "p", assay = c("a", "b", "c"), ceiling = c(1.00, 0.995, 0.90),
    lower = NA_real_, min_depth = 5L, mean_depth = 5, verdict = "resolvable"))
  ts <- tie_set(res, 0.01)
  expect_setequal(ts, c("a", "b"))                    # c is 0.10 behind
  expect_identical(unit_of(ts), "assay")
  expect_setequal(tie_set(res, 0.2), c("a", "b", "c"))
})

test_that("an assay with no ceiling cannot enter the tie-set", {
  res <- resolvability(data.frame(
    panel = "p", assay = c("a", "b"), ceiling = c(1, NA), lower = NA_real_,
    min_depth = 5L, mean_depth = 5, verdict = c("resolvable", "insufficient_evidence")))
  expect_identical(as.character(tie_set(res, 0.01)), "a")
})

test_that("an unassigned verdict is a legal state, distinct from a refusal", {
  # resolve() leaves verdict NA because assigning one needs the frozen abstention rule, which
  # D29 defers to the end of Stage 6. NA means the rule has not run; insufficient_evidence
  # means it ran and refused. Conflating them would hide which happened.
  res <- resolve(panel("T", "N1"), list(A_WORKS), distinct_store())
  expect_true(is.na(res$verdict))
  expect_silent(validate_resolvability(res))
  bad <- data.table::copy(res); bad$verdict <- "probably_fine"
  expect_error(validate_resolvability(bad), "Unknown verdict")
})

test_that("constraints are applied before the tie-set is formed", {
  out <- recommend(panel("T", "N1"), list(A_WORKS, A_FAILS), distinct_store(),
                   tolerance = 0.01, feasible = "works")
  expect_identical(nrow(out$resolvability), 1L)       # the infeasible assay never ran
  expect_identical(as.character(out$tie_set), "works")
  expect_identical(unit_of(out$tie_set), "assay")
  expect_identical(out$n_excluded_by_constraints, 1L)
})

test_that("constraints removing every candidate is reported, not worked around", {
  expect_error(recommend(panel("T", "N1"), list(A_WORKS), distinct_store(),
                         tolerance = 0.01, feasible = "nothing_we_have"),
               "removed every candidate")
})

test_that("resolve refuses an empty assay list", {
  expect_error(resolve(panel("T", "N1"), list(), distinct_store()), "at least one")
})

test_that("the print method says when no verdict has been assigned", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), distinct_store())
  msg <- paste(capture.output(print(res), type = "message"), collapse = " ")
  expect_match(msg, "not yet assigned=1")
  expect_match(msg, "frozen abstention rule")
  expect_match(msg, "min_depth 1")
})

test_that("the print method counts assigned verdicts when they exist", {
  res <- resolvability(data.frame(
    panel = "p", assay = c("a", "b"), ceiling = c(1, 0.5), lower = NA_real_,
    min_depth = 5L, mean_depth = 5, verdict = c("resolvable", "not_resolvable")))
  msg <- paste(capture.output(print(res), type = "message"), collapse = " ")
  expect_match(msg, "resolvable=1")
  expect_match(msg, "not_resolvable=1")
  expect_false(grepl("not yet assigned", msg))
})

# ---- the observations cache is a memoisation, asserted not assumed ---------------------------

test_that("resolving from a cache gives exactly the same table as resolving without one", {
  # ispcr() is row-wise over the store and its output carries species, so restricting a
  # whole-store run to one panel's members must equal a fresh run on that subset. If this ever
  # stops holding, the cache is no longer a memoisation and the speed-up is buying wrong numbers.
  st <- mk_store(c("T", "T", "N1", "N1", "N2"), paste0("G", 1:5),
                 c("T|S1", "T|S2", "N1|S1", "N1|S2", "N2|S1"),
                 c("AAAACCCCGGGGTTTT", "AAAACCCCGGGGTTTA", "TTTTGGGGCCCCAAAA",
                   "TTTTGGGGCCCCAAAC", "AAAACCCCGGGGTTTT"))
  pnl <- panel("T", c("N1", "N2"))
  plain  <- resolve(pnl, list(A_WORKS, A_FAILS), st)
  cache  <- ispcr_cache(st, list(A_WORKS, A_FAILS))
  cached <- resolve(pnl, list(A_WORKS, A_FAILS), st, observations = cache)
  expect_identical(as.data.frame(plain), as.data.frame(cached))
  expect_identical(unit_of(plain), unit_of(cached))
  expect_identical(unit_of(cache), "assay")
  expect_setequal(names(cache), c("works", "fails"))
})

test_that("the cache still works when the store is wider than the panel", {
  # the whole point: one cache over a store covering many panels
  wide <- mk_store(c("T", "N1", "N2", "OTHER"), paste0("G", 1:4),
                   c("T|S1", "N1|S1", "N2|S1", "OTHER|S1"),
                   c("AAAACCCCGGGGTTTT", "TTTTGGGGCCCCAAAA", "GGGGTTTTAAAACCCC",
                     "CCCCAAAATTTTGGGG"))
  pnl <- panel("T", c("N1", "N2"))
  narrow <- reference_store(as.data.frame(wide)[as.data.frame(wide)$species != "OTHER", ])
  plain  <- resolve(pnl, list(A_WORKS), narrow)
  cached <- resolve(pnl, list(A_WORKS), wide, observations = ispcr_cache(wide, list(A_WORKS)))
  expect_identical(as.data.frame(plain), as.data.frame(cached))
})

test_that("a cache that does not cover the panel is an error, not an unamplified panel", {
  st <- mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"),
                 c("AAAACCCCGGGGTTTT", "TTTTGGGGCCCCAAAA"))
  other <- mk_store(c("X", "Y"), c("G9", "G8"), c("X|S1", "Y|S1"),
                    c("AAAACCCCGGGGTTTT", "TTTTGGGGCCCCAAAA"))
  expect_error(resolve(panel("T", "N1"), list(A_WORKS), st,
                       observations = ispcr_cache(other, list(A_WORKS))), "cover none")
  expect_error(resolve(panel("T", "N1"), list(A_WORKS), st,
                       observations = list(somethingelse = ispcr_cache(st, list(A_WORKS))[[1]])),
               "no entry for assay")
  expect_error(resolve(panel("T", "N1"), list(A_WORKS), st, observations = list()),
               "named list")
  # a cache stripped to observation_columns() has lost species and must say so, not guess
  bare <- observation(ispcr_cache(st, list(A_WORKS))[["works"]])
  expect_error(resolve(panel("T", "N1"), list(A_WORKS), st,
                       observations = list(works = bare)), "no species column")
})

test_that("a cache entry that looks right but skipped the observation constructor is refused at the door (Q29)", {
  # Found 27 November 2026 in a hand-written analysis script, not the package: reading a flat
  # TSV with fread() and split()-ing it by assay produces an object with every right-looking
  # column, including species, but no <observation> class - because it never went through
  # observation()/ispcr(). That used to surface only deep inside collisions_build(), on
  # whichever panel happened to be the first with real product on both sides, as a bare "Not an
  # <observation>" with no indication of which cache entry was the problem. This is the third
  # instance of that shape of defect; resolve() now checks every entry's class itself, up front.
  real <- ispcr_cache(mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"),
                               c("AAAACCCCGGGGTTTT", "TTTTGGGGCCCCAAAA")), list(A_WORKS))
  fake <- as.data.frame(real[["works"]])          # every right column, no observation class
  expect_false(inherits(fake, "observation"))
  st <- mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"),
                c("AAAACCCCGGGGTTTT", "TTTTGGGGCCCCAAAA"))
  expect_error(resolve(panel("T", "N1"), list(A_WORKS), st, observations = list(works = fake)),
               "not.*observation")
})

test_that("combining per-label caches with rbindlist must not lose the observation class", {
  # The bug this guards: data.table::rbindlist() strips the `observation` S3 class, and the loss
  # is invisible until a panel with real amplification on both sides reaches collisions_build(),
  # which requires an <observation>. A panel with zero amplification on one side short-circuits
  # before that check and looks fine, so this bug silently killed only the panels with a result
  # worth having. Found 25 Nov 2026 in results/a3_1/run_five_habitats.R, where it destroyed 95
  # of 101 runnable panels in the first five-habitat run.
  st <- mk_store(c("T", "T", "N1"), c("G1", "G2", "G3"), c("T|S1", "T|S2", "N1|S1"),
                 c("AAAACCCCGGGGTTTT", "AAAACCCCGGGGTTTA", "TTTTGGGGCCCCAAAA"))
  per_label <- lapply(c("T", "N1"), function(lab)
    ispcr_cache(reference_store(as.data.frame(st)[as.data.frame(st)$species == lab, ]),
               list(A_WORKS)))
  per_label_entries <- lapply(per_label, function(x) x[["works"]])
  combined_bare <- data.table::rbindlist(per_label_entries)
  expect_false(inherits(combined_bare, "observation"))      # documents the defect exists upstream

  combined <- observation_rbind(per_label_entries)             # the fix: not observation()
  expect_true(inherits(combined, "observation"))
  expect_true("species" %in% names(combined))                  # observation() alone would drop this

  pnl <- panel("T", "N1")
  plain  <- resolve(pnl, list(A_WORKS), st)
  cached <- resolve(pnl, list(A_WORKS), st, observations = list(works = combined))
  expect_identical(as.data.frame(plain), as.data.frame(cached))
  # the point of the bug: this panel has real product on both sides and reaches
  # collisions_build(), which a bare combined cache would have failed
  expect_false(is.na(plain$ceiling))
})
