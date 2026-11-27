# A2.9 - abstain.R, applying the frozen abstention rule. Two gates in order: D61's two depth
# fields, then the deficit comparison with NO margin (D57 descends the estimator, so neither
# bound form is adopted). D60 needs reason classes, not just verdicts, because its denominator is
# depth-based refusals only and D65 excludes taxonomic ones.

F_P <- "ACGTACGTAC"; R_P <- "TTGCATTGCA"

mk_template <- function(insert) paste0("AAAAA", F_P, insert, reverse_complement(R_P), "TTTTT")

mk_store <- function(species, genome, isolate_group, insert) {
  reference_store(data.frame(
    species = species, isolate_group = isolate_group, genome = genome,
    seq = vapply(insert, mk_template, character(1), USE.NAMES = FALSE),
    coords = "1-60", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-25", sequence_checksum = "x", taxonomy_version = "v1",
    stringsAsFactors = FALSE))
}

A_WORKS <- assay("works", F_P, R_P, read_layout = "SE", read_length = 500L,
                 min_merge_overlap = 0L)
A_FAILS <- assay("fails", "GGGGGGGGGG", "CCCCCCCCCC", read_layout = "SE",
                 read_length = 500L, min_merge_overlap = 0L)
# same primers, different name: this test is about the summary's bookkeeping across rows, not
# about two assays behaving differently
A_WORKS2 <- assay("works2", F_P, R_P, read_layout = "SE", read_length = 500L,
                  min_merge_overlap = 0L)

# Distinct inserts built from ACGT only. A digit in a template is a non-concrete base and
# ispcr() refuses to match one as a wildcard, which is correct and killed the first fixture.
dna4 <- function(i) paste0(c("A", "C", "G", "T")[c((i %/% 64L) %% 4L, (i %/% 16L) %% 4L,
                                                   (i %/% 4L) %% 4L, i %% 4L) + 1L],
                           collapse = "")

# A deep panel: 14 isolate groups each side clears the deposits tier's 13 on both fields.
deep_store <- function(target_collides = FALSE) {
  n <- 14L
  sfx <- vapply(seq_len(n), dna4, character(1))
  t_ins <- paste0("AAAACCCC", sfx)
  n_ins <- if (target_collides) t_ins else paste0("TTTTGGGG", sfx)
  mk_store(rep(c("T", "N1"), each = n), paste0("G", seq_len(2L * n)),
           c(sprintf("T|S%d", seq_len(n)), sprintf("N1|S%d", seq_len(n))),
           c(t_ins, n_ins))
}

thin_store <- function() mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"),
                                  c("AAAACCCCGGGGTTTT", "TTTTGGGGCCCCAAAA"))

ab <- function(res, ...) suppressWarnings(
  abstain(res, "deposits_16s", "adult_gut", tolerance = 0.01, ...))

# ---- the two gates, in order ----------------------------------------------------------------

test_that("a panel below D61's depth gate gets the row's verdict_if_below", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), thin_store())
  out <- ab(res)
  expect_identical(out$verdict, "insufficient_evidence")   # R01's verdict_if_below
  expect_identical(out$reason_class, "below_rule_depth")
  expect_match(out$reason, "target depth 1 against 13")
  expect_identical(out$rule_id, "R01")
  expect_false(out$in_secondary_denominator)
})

test_that("the depth gate names which of the two fields failed", {
  # deep target, thin neighbour: min_depth alone could not tell this from the reverse
  st <- mk_store(c(rep("T", 14L), "N1"), paste0("G", seq_len(15L)),
                 c(sprintf("T|S%d", seq_len(14L)), "N1|S1"),
                 c(paste0("AAAACCCC", vapply(seq_len(14L), dna4, character(1))),
                   "TTTTGGGGCCCCAAAA"))
  out <- ab(resolve(panel("T", "N1"), list(A_WORKS), st))
  expect_identical(out$reason_class, "below_rule_depth")
  expect_match(out$reason, "neighbour below rule R01")
  expect_false(grepl("both below", out$reason))
})

test_that("a panel clearing the gate with a distinct target is resolvable", {
  out <- ab(resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE)))
  expect_identical(out$verdict, "resolvable")
  expect_identical(out$reason_class, "deficit_below_tolerance")
  expect_match(out$reason, "no margin applied")
  expect_false(out$in_secondary_denominator)
})

test_that("a panel clearing the gate whose target collides is not_resolvable and counts", {
  out <- ab(resolve(panel("T", "N1"), list(A_WORKS), deep_store(TRUE)))
  expect_identical(out$verdict, "not_resolvable")
  expect_identical(out$reason_class, "deficit_at_or_above_tolerance")
  expect_true(out$in_secondary_denominator)             # the only class D60 counts
})

# ---- no margin is applied, and that is D57 --------------------------------------------------

test_that("the comparison is against the observed deficit alone", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  # a ceiling of exactly 1 - tolerance must fall on the not_resolvable side: the test is
  # deficit < tolerance, so equality refuses rather than serves
  res$ceiling <- 0.99
  expect_identical(ab(res)$verdict, "not_resolvable")
  res$ceiling <- 0.991
  expect_identical(ab(res)$verdict, "resolvable")
})

# ---- D65, and D60's denominator -------------------------------------------------------------

test_that("D65's taxonomic refusal is not_resolvable but is excluded from the denominator", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  out <- ab(res, shared_reference_taxon = TRUE)
  expect_identical(out$verdict, "not_resolvable")
  expect_identical(out$reason_class, "reference_taxon_shared")
  expect_false(out$in_secondary_denominator)            # cannot be wrong, so cannot dilute
  expect_match(out$reason, "one taxon for both labels")
})

test_that("D65 overrides the deficit comparison rather than following it", {
  # a panel that would have been resolvable is still refused, because the reference cannot
  # distinguish the two labels whatever the sequences say
  out <- ab(resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE)),
            shared_reference_taxon = TRUE)
  expect_identical(out$verdict, "not_resolvable")
})

test_that("shared_reference_taxon must be supplied, never inferred", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  expect_error(ab(res, shared_reference_taxon = NA), "no.*NA")
  expect_error(ab(res, shared_reference_taxon = c(TRUE, FALSE)), "length 1 or 1")
  expect_error(ab(res, shared_reference_taxon = "yes"), "must be logical")
})

test_that("abstain_summary keeps the two denominators apart", {
  # two assays rather than rbind: rbind() on a resolvability drops the class, and
  # validate_resolvability() is right to refuse the result
  res <- resolve(panel("T", "N1"), list(A_WORKS, A_WORKS2), deep_store(TRUE))
  expect_identical(nrow(res), 2L)
  out <- ab(res, shared_reference_taxon = c(FALSE, TRUE))
  s <- abstain_summary(out)
  expect_identical(s$n_not_resolvable, 2L)
  expect_identical(s$n_in_secondary_denominator, 1L)
  expect_identical(s$n_excluded_taxonomic, 1L)
  expect_identical(unit_of(s), "panel-assay")
})

# ---- rows resolve() already settled ---------------------------------------------------------

test_that("a row resolve() already called insufficient_evidence is not revisited", {
  res <- resolve(panel("T", "N1"), list(A_WORKS, A_FAILS), deep_store(FALSE))
  out <- ab(res)
  failed <- out[out$assay == "fails", ]
  expect_identical(failed$verdict, "insufficient_evidence")
  expect_identical(failed$reason_class, "no_usable_product")
  expect_false(failed$in_secondary_denominator)
  worked <- out[out$assay == "works", ]
  expect_identical(worked$verdict, "resolvable")        # the other row is still decided
})

# ---- the arguments the rule cannot default --------------------------------------------------

test_that("tier, habitat and tolerance are all required", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  expect_error(abstain(res, "deposits_16s", "adult_gut"), "tolerance.*is required")
  expect_error(abstain(res, tolerance = 0.01), "both required")
  expect_error(suppressWarnings(abstain(res, "deposits_16s", "adult_gut", tolerance = 0)),
               "single positive number")
})

test_that("a tier and habitat marked not applicable under D43 refuses to return verdicts", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  expect_error(suppressWarnings(
    abstain(res, "complete_genomes", "oral", tolerance = 0.01)), "applicable = no")
  expect_error(suppressWarnings(
    abstain(res, "complete_genomes", "adult_gut", tolerance = 0.01)), "applicable = no")
})

test_that("min_depth cannot stand in for the two depth fields", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  res$target_depth <- NULL
  expect_error(ab(res), "target_depth")
})

test_that("an unknown neighbour depth fails the gate rather than passing it", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  res$neighbour_depth <- NA_integer_
  out <- ab(res)
  expect_identical(out$reason_class, "neighbour_depth_unknown")
  expect_identical(out$verdict, "insufficient_evidence")
})

# ---- the freeze ------------------------------------------------------------------------------

test_that("applying an unfrozen rule warns, and require_frozen refuses", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE))
  expect_false(refusal_rule_frozen()$frozen)            # D29 defers to Stage 6 exit
  expect_warning(abstain(res, "deposits_16s", "adult_gut", tolerance = 0.01),
                 "unfrozen refusal rule")
  expect_error(abstain(res, "deposits_16s", "adult_gut", tolerance = 0.01,
                       require_frozen = TRUE), "not frozen")
})

test_that("the provisional status travels onto every row", {
  out <- ab(resolve(panel("T", "N1"), list(A_WORKS), deep_store(FALSE)))
  expect_identical(out$rule_status, "provisional")
})

# ---- the output contract ---------------------------------------------------------------------

test_that("every row carries a verdict, a reason and a reason class", {
  out <- ab(resolve(panel("T", "N1"), list(A_WORKS, A_FAILS), deep_store(FALSE)))
  expect_false(anyNA(out$verdict))
  expect_true(all(nzchar(out$reason)))
  expect_true(all(out$reason_class %in% abstain_reason_classes()))
  expect_identical(unit_of(out), "panel-assay")
  expect_s3_class(out, "resolvability")
  expect_false(anyNA(out$min_depth))                    # Stage 2.3 rule 8 still holds
})

test_that("reason classes are a closed set", {
  expect_identical(length(abstain_reason_classes()), 7L)
  expect_false(anyDuplicated(abstain_reason_classes()) > 0)
  expect_identical(unit_of(abstain_reason_classes()), NA_character_)
})

test_that("the applied tolerance is carried on every row, not restated by the caller", {
  # D21: a decision-relevant number that lives in two places can disagree. The report reads
  # what was applied.
  out <- ab(resolve(panel("T", "N1"), list(A_WORKS, A_FAILS), deep_store(FALSE)))
  expect_identical(unique(out$tolerance), 0.01)
  expect_identical(length(out$tolerance), nrow(out))
})
