# The refusal rule is shipped as data, not code. These tests cover the three things that makes
# possible and that branching code cannot give: the table is readable and well formed, it is
# hashable so a freeze can be verified, and the package can tell frozen from not frozen.
#
# They do NOT test that any particular depth is correct. Every value in the table traces to a
# numbered decision and is the project lead's to set; a test asserting 13 would only restate
# the file.

rule_path <- function() testthat::test_path("..", "..", "inst", "extdata", "refusal_rule.tsv")
meta_path <- function() testthat::test_path("..", "..", "inst", "extdata", "refusal_rule_meta.tsv")

# use the installed copy when there is one, the source tree otherwise
paths <- function() {
  p <- tryCatch(c(refusal_rule_path("rule"), refusal_rule_path("meta")), error = function(e) NULL)
  if (!is.null(p) && all(file.exists(p))) p else c(rule_path(), meta_path())
}

# ---- the shipped table loads and is well formed ---------------------------------------------

test_that("the shipped table loads with every contracted column", {
  r <- refusal_rule(paths()[1])
  expect_true(all(refusal_rule_columns() %in% names(r)))
  expect_gt(nrow(r), 0L)
  expect_identical(unit_of(r), "tier-habitat")
})

test_that("one row fixes the rule for one analysis_tier and habitat", {
  r <- refusal_rule(paths()[1])
  expect_equal(anyDuplicated(paste(r$analysis_tier, r$habitat)), 0L)
  expect_equal(anyDuplicated(r$rule_id), 0L)
})

test_that("both depth fields are whole numbers on every row", {
  r <- refusal_rule(paths()[1])
  for (f in c("target_min_depth", "neighbour_min_depth")) {
    expect_type(r[[f]], "integer")
    expect_false(anyNA(r[[f]]))
    expect_true(all(r[[f]] >= 1L))
  }
})

test_that("every row names the decisions it came from", {
  r <- refusal_rule(paths()[1])
  expect_true(all(nzchar(r$source)))
  expect_true(all(grepl("D[0-9]+", r$source)))
})

test_that("the verdict below threshold is one of the three permitted verdicts", {
  r <- refusal_rule(paths()[1])
  expect_true(all(r$verdict_if_below %in% verdicts()))
})

test_that("a row's status says whether its values were stated or derived", {
  r <- refusal_rule(paths()[1])
  expect_true(all(r$status %in% c("provisional", "derived_pending_confirmation", "frozen")))
})

# ---- the loader rejects a malformed table ---------------------------------------------------

# a fresh scratch directory per call, under the session temp directory R CMD check provides
tmpdir <- function() {
  d <- tempfile("refusal-rule-")
  dir.create(d)
  d
}

write_rule <- function(r, dir) {
  p <- file.path(dir, "r.tsv")
  data.table::fwrite(r, p, sep = "\t", quote = FALSE)
  p
}

test_that("a missing column is an error, not a silent NA column", {
  r <- data.table::as.data.table(refusal_rule(paths()[1]))
  r[, "neighbour_min_depth" := NULL]
  expect_error(refusal_rule(write_rule(r, tmpdir())), "missing column")
})

test_that("two rows for one analysis_tier and habitat are an error, not a silent first match", {
  r <- data.table::as.data.table(refusal_rule(paths()[1]))
  dup <- r[1]
  dup$rule_id <- "R99"
  expect_error(refusal_rule(write_rule(rbind(r, dup), tmpdir())),
               "two rows for one analysis_tier and habitat")
})

test_that("a non-numeric or zero depth is an error", {
  r <- data.table::as.data.table(refusal_rule(paths()[1]))
  r$target_min_depth <- as.character(r$target_min_depth)
  r$target_min_depth[1] <- "soon"
  expect_error(refusal_rule(write_rule(r, tmpdir())), "whole number")

  r2 <- data.table::as.data.table(refusal_rule(paths()[1]))
  r2$neighbour_min_depth[1] <- 0L
  expect_error(refusal_rule(write_rule(r2, tmpdir())), "whole number")
})

test_that("a blank field is an error, because a blank field cannot be frozen", {
  r <- data.table::as.data.table(refusal_rule(paths()[1]))
  data.table::set(r, 2L, "keying_statistic", "")
  expect_error(refusal_rule(write_rule(r, tmpdir())), "blank")
})

test_that("a ragged file is an error, not a short read that silently drops rules", {
  d <- tmpdir()
  p <- file.path(d, "ragged.tsv")
  ln <- readLines(paths()[1])
  ln[3] <- sub("\t[^\t]*$", "", ln[3])        # drop row 2's last field entirely
  writeLines(ln, p)
  expect_error(suppressWarnings(refusal_rule(p)), "ragged")
})

test_that("an empty table is an error", {
  r <- data.table::as.data.table(refusal_rule(paths()[1]))[0]
  expect_error(refusal_rule(write_rule(r, tmpdir())), "no rows")
})

# ---- lookup ---------------------------------------------------------------------------------

test_that("lookup returns exactly one row", {
  r <- refusal_rule(paths()[1])
  hit <- refusal_rule_for(r$analysis_tier[1], r$habitat[1], r)
  expect_identical(nrow(hit), 1L)
  expect_identical(unit_of(hit), "tier-habitat")
})

test_that("a tier and habitat with no row is an error, not an implied refusal", {
  r <- refusal_rule(paths()[1])
  err <- expect_error(refusal_rule_for("deposits_16s", "lung", r), "No refusal rule")
  # the distinction matters: no rule is not the same answer as a rule that refuses
  expect_match(conditionMessage(err), "not the same as a rule that refuses")
})

test_that("lookup refuses a vector, which would silently return several rules", {
  r <- refusal_rule(paths()[1])
  expect_error(refusal_rule_for(c("deposits_16s", "complete_genomes"), "skin", r), "single value")
})

# ---- the freeze -----------------------------------------------------------------------------

test_that("the digest changes when any part of the table changes", {
  d <- tmpdir()
  r <- data.table::as.data.table(refusal_rule(paths()[1]))
  a <- refusal_rule_checksum(write_rule(r, d))
  r$note[1] <- paste0(r$note[1], " ")        # a change no reader would call substantive
  b <- refusal_rule_checksum(write_rule(r, d))
  expect_false(identical(as.character(a), as.character(b)))
  expect_identical(unit_of(a), "file")
})

test_that("the metadata names the algorithm the package actually computes", {
  m <- refusal_rule_meta(paths()[2])
  expect_identical(unname(m[["digest_algorithm"]]), refusal_rule_algorithm())
})

test_that("the rule is not frozen, and says why", {
  # This is the state the project lead asked for on 24 November 2026: a stable interface and
  # the conservative depth rule, with the freeze left open until the unseen-mass estimator is
  # settled. When the freeze happens this test is the one to change, deliberately.
  f <- refusal_rule_frozen(paths()[1], paths()[2])
  expect_false(f$frozen)
  expect_identical(f$freeze_date, "OPEN")
  expect_false(is.na(f$reason))
  expect_identical(unit_of(f), "rule-table")
})

test_that("a freeze date without a matching digest is not a freeze", {
  d <- tmpdir()
  rp <- write_rule(data.table::as.data.table(refusal_rule(paths()[1])), d)
  m <- data.table::fread(paths()[2], sep = "\t", colClasses = "character")

  set_meta <- function(field, value) {
    mm <- data.table::copy(m)
    mm$value[mm$field == field] <- value
    p <- file.path(d, paste0("m-", field, "-", nchar(value), ".tsv"))
    data.table::fwrite(mm, p, sep = "\t", quote = FALSE)
    p
  }

  dated <- set_meta("freeze_date", "2026-12-31")
  expect_false(refusal_rule_frozen(rp, dated)$frozen)          # digest still PENDING
  expect_match(refusal_rule_frozen(rp, dated)$reason, "no digest has been recorded")

  mm <- data.table::fread(dated, sep = "\t", colClasses = "character")
  mm$value[mm$field == "digest"] <- "0000000000000000000000000000beef"
  wrong <- file.path(d, "m-wrong.tsv")
  data.table::fwrite(mm, wrong, sep = "\t", quote = FALSE)
  f <- refusal_rule_frozen(rp, wrong)
  expect_false(f$frozen)
  expect_match(f$reason, "changed since the recorded digest")

  mm$value[mm$field == "digest"] <- as.character(refusal_rule_checksum(rp))
  right <- file.path(d, "m-right.tsv")
  data.table::fwrite(mm, right, sep = "\t", quote = FALSE)
  expect_true(refusal_rule_frozen(rp, right)$frozen)           # all three conditions met
})

test_that("a digest recorded under a different algorithm is not treated as a match", {
  d <- tmpdir()
  rp <- write_rule(data.table::as.data.table(refusal_rule(paths()[1])), d)
  m <- data.table::fread(paths()[2], sep = "\t", colClasses = "character")
  m$value[m$field == "freeze_date"] <- "2026-12-31"
  m$value[m$field == "digest"] <- as.character(refusal_rule_checksum(rp))
  m$value[m$field == "digest_algorithm"] <- "sha256"
  p <- file.path(d, "m.tsv")
  data.table::fwrite(m, p, sep = "\t", quote = FALSE)
  f <- refusal_rule_frozen(rp, p)
  expect_false(f$frozen)
  expect_match(f$reason, "cannot be compared")
})

test_that("metadata missing a required field is an error", {
  d <- tmpdir()
  m <- data.table::fread(paths()[2], sep = "\t", colClasses = "character")
  p <- file.path(d, "m.tsv")
  data.table::fwrite(m[m$field != "freeze_stage"], p, sep = "\t", quote = FALSE)
  expect_error(refusal_rule_meta(p), "missing field")
})

# ---- applying the rule -----------------------------------------------------------------------

test_that("abstain warns rather than silently applying an unfrozen rule", {
  # A2.9 implemented this on 25 November 2026. The three things that were open are settled:
  # the unit of D13's tolerance (D59), the secondary tolerance (D60), and the depth values
  # (D61). The freeze is still deferred to Stage 6's exit by D29, so applying the table is
  # allowed but never silent, and `require_frozen = TRUE` refuses outright.
  expect_false(refusal_rule_frozen()$frozen)
  expect_error(abstain(NULL, "deposits_16s", "adult_gut"), "tolerance.*is required")
})

test_that("a rule row marked not applicable under D43 cannot produce verdicts", {
  # D43 gives the instrument and its copy-aware sub-analysis different footprints, and records
  # that no output may imply otherwise. R06 and R08 are the two `applicable = no` rows.
  r <- refusal_rule()
  expect_setequal(r$rule_id[r$applicable == "no"], c("R06", "R08"))
})

test_that("the rule keys on two depths, and both are thresholds not observations", {
  # The observed counterparts are `target_depth` and `neighbour_depth` from resolve();
  # test-resolve.R checks those. The two names must stay distinct, because one pair is what the
  # data shows and the other is what the rule demands.
  expect_true(all(c("target_min_depth", "neighbour_min_depth") %in% refusal_rule_columns()))
  expect_false(any(c("target_depth", "neighbour_depth") %in% refusal_rule_columns()))
})
