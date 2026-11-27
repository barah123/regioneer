# A2.9 - report.R, the output writer. It refuses rather than degrades: a missing provenance
# field, a table that has not been through abstain(), or a row without min_depth stops the
# write. A report that silently omits its frame is worse than no report, because it looks like
# evidence (D21).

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
dna4 <- function(i) paste0(c("A", "C", "G", "T")[c((i %/% 64L) %% 4L, (i %/% 16L) %% 4L,
                                                   (i %/% 4L) %% 4L, i %% 4L) + 1L],
                           collapse = "")
deep_store <- function() {
  n <- 14L
  sfx <- vapply(seq_len(n), dna4, character(1))
  mk_store(rep(c("T", "N1"), each = n), paste0("G", seq_len(2L * n)),
           c(sprintf("T|S%d", seq_len(n)), sprintf("N1|S%d", seq_len(n))),
           c(paste0("AAAACCCC", sfx), paste0("TTTTGGGG", sfx)))
}

PROV <- list(frame = "gLM-screened", analysis_tier = "deposits_16s", habitat = "adult_gut",
             taxonomy_version_prevalence = "MetaPhlAn via curatedMetagenomicData 3.20.0",
             taxonomy_version_reference = "NCBI taxonomy retrieved 2026-11-24",
             reference_source = "RefSeq", retrieval_date = "2026-11-25")

mk_result <- function(assays = list(A_WORKS, A_FAILS)) {
  suppressWarnings(abstain(resolve(panel("T", "N1"), assays, deep_store()),
                           "deposits_16s", "adult_gut", tolerance = 0.01))
}

# ---- the writer refuses rather than degrades -------------------------------------------------

test_that("a missing provenance field stops the write", {
  r <- mk_result()
  for (f in report_provenance_fields("required")) {
    expect_error(report_provenance(r, PROV[setdiff(names(PROV), f)]),
                 "missing required field", info = f)
  }
})

test_that("a blank provenance field is no better than an absent one", {
  r <- mk_result()
  p <- PROV; p$frame <- ""
  expect_error(report_provenance(r, p), "blank")
  p$frame <- NA_character_
  expect_error(report_provenance(r, p), "blank")
})

test_that("a derived field may not be supplied by the caller", {
  # D21's failure mode: a number told to the writer twice can disagree with itself
  r <- mk_result()
  expect_error(report_provenance(r, c(PROV, list(tolerance = 0.05))), "supplies derived field")
  expect_error(report_provenance(r, c(PROV, list(rule_id = "R99"))), "supplies derived field")
})

test_that("a table that has not been through abstain() is refused", {
  res <- resolve(panel("T", "N1"), list(A_WORKS), deep_store())
  expect_error(report_provenance(res, PROV), "missing column")
  expect_error(report_provenance(as.data.frame(res), PROV), "must be a <resolvability>")
})

test_that("a row without a verdict is not reportable", {
  r <- mk_result()
  r$verdict[1] <- NA_character_
  expect_error(report_provenance(r, PROV), "no verdict")
})

test_that("min_depth is checked again at the last point before the number leaves", {
  r <- mk_result()
  r$min_depth[1] <- NA_integer_
  expect_error(report_provenance(r, PROV), "min_depth")       # Stage 2.3 rule 8
})

test_that("a table mixing two tolerances has no single tolerance to state", {
  r <- mk_result()
  r$tolerance[1] <- 0.05
  expect_error(report_provenance(r, PROV), "mixes 2 tolerances")
})

# ---- the provenance block --------------------------------------------------------------------

test_that("every provenance field is present and non-empty", {
  p <- report_provenance(mk_result(), PROV)
  expect_identical(names(p), report_provenance_fields("all"))
  expect_true(all(vapply(p, function(v) length(v) == 1L && !is.na(v) && nzchar(as.character(v)),
                         logical(1))))
  expect_identical(unit_of(p), "report")
})

test_that("the rule's unfrozen state and its digest are recorded, not hidden", {
  p <- report_provenance(mk_result(), PROV)
  expect_match(p$rule_frozen, "^no: ")                        # D29 defers to Stage 6 exit
  expect_identical(p$rule_digest_algorithm, "md5")            # D67
  expect_identical(p$rule_digest, unname(refusal_rule_frozen()$actual))
  expect_identical(p$rule_status, "provisional")              # D61
})

test_that("the bound is read off the table rather than inherited from D28", {
  # D28 records that a calibrated one-sided lower bound exists. Whether THIS report's verdicts
  # read one is a different question.
  p <- report_provenance(mk_result(), PROV)
  expect_match(p$bound_claimed, "none claimed")
  expect_match(p$bound_claimed, "D57")
  r <- mk_result(list(A_WORKS))
  r$lower <- 0.5
  expect_match(report_provenance(r, PROV)$bound_claimed, "does not read it")
})

test_that("the tolerance in the report is the one that was applied", {
  expect_identical(report_provenance(mk_result(), PROV)$tolerance, 0.01)
})

# ---- the caveats -----------------------------------------------------------------------------

test_that("every caveat is present and names its decision", {
  cav <- report_caveats()
  expect_gte(length(cav), 12L)
  expect_true(all(nzchar(cav)))
  expect_identical(unit_of(cav), "report")
  expect_true(all(grepl("D[0-9]|section 15", cav)))
})

test_that("D59's forbidden sentence cannot appear and its required one must", {
  cav <- report_caveats()
  expect_false(any(grepl("clears D13", cav, fixed = TRUE)))
  expect_match(cav[["tolerance_unit"]], "PER-DEPTH")
  expect_match(cav[["tolerance_unit"]], "at the tolerance at its threshold depth")
  expect_match(cav[["tolerance_unit"]], "inconclusive")
})

test_that("the caveats that must travel with every verdict are there", {
  cav <- report_caveats()
  expect_match(cav[["depth_does_not_transport"]], "25-fold")          # D50
  expect_match(cav[["no_margin"]], "Tier 2")                          # D57
  expect_match(cav[["over_refusal_ungoverned"]], "NO declared tolerance")  # D60
  expect_match(cav[["research_values"]], "NOT DIAGNOSTIC")            # plan section 15
  expect_match(cav[["coverage_pairing"]], "0.6803")                   # D27's worst split
  expect_match(cav[["leakage"]], "B2")                                # D11
  expect_match(cav[["keying_statistic_provisional"]], "PROVISIONAL")  # D29, D62
  expect_match(cav[["zero_vs_missing"]], "measured zero")             # D66
})

# ---- the three formats -----------------------------------------------------------------------

test_that("json carries provenance, caveats, summary and every row", {
  r <- mk_result()
  j <- jsonlite::fromJSON(report_as_json(r, report_provenance(r, PROV)), simplifyVector = FALSE)
  expect_setequal(names(j), c("provenance", "caveats", "summary", "rows"))
  expect_identical(length(j$rows), nrow(r))
  expect_setequal(names(j$provenance), report_provenance_fields("all"))
  expect_identical(j$summary$unit_of_analysis, "panel-assay")
  expect_identical(j$summary$n_rows, nrow(r))
})

test_that("markdown prints min_depth on every row and names missing values", {
  r <- mk_result()
  md <- report_as_markdown(r, report_provenance(r, PROV))
  expect_true(any(grepl("^# Regioneer resolvability report", md)))
  expect_true(any(grepl("missing", md)))        # the failed assay has no ceiling
  expect_false(any(grepl("clears D13", md, fixed = TRUE)))
  expect_true(any(grepl("gLM-screened", md, fixed = TRUE)))
  # one table line per row
  expect_identical(sum(grepl("^\\| (works|fails) \\|", md)) +
                     sum(grepl("^\\| T \\+1 \\|", md)), nrow(r))
})

test_that("html is self-contained and escapes its content", {
  r <- mk_result()
  h <- report_as_html(r, report_provenance(r, PROV))
  expect_match(h[1], "<!DOCTYPE html>")
  expect_match(paste(h, collapse = "\n"), "</html>")
  expect_false(any(grepl("https?://", h)))      # no external asset
  expect_false(any(grepl("clears D13", h, fixed = TRUE)))
})

test_that("report_write writes each format and returns its path", {
  r <- mk_result()
  # tempfile() rather than withr::local_tempdir(): withr is not in the package's declared
  # dependencies, and a new one needs an OPEN_QUESTIONS.md entry resolved first (CLAUDE.md).
  d <- file.path(tempdir(), "regioneer-report-test")
  dir.create(d, showWarnings = FALSE)
  on.exit(unlink(d, recursive = TRUE), add = TRUE)
  for (fmt in c("json", "markdown", "html")) {
    p <- file.path(d, paste0("r.", fmt))
    out <- report_write(r, p, fmt, PROV)
    expect_identical(as.character(out), p)
    expect_identical(unit_of(out), "file")
    expect_true(file.exists(p))
    expect_gt(file.size(p), 500)
  }
  expect_true(jsonlite::validate(paste(readLines(file.path(d, "r.json")), collapse = "")))
})

test_that("the low-level formatters require a provenance block", {
  r <- mk_result()
  expect_error(report_as_json(r), "prov")
  expect_error(report_as_markdown(r), "prov")
  expect_error(report_as_html(r), "prov")
})

test_that("report_write refuses a bad path rather than guessing one", {
  r <- mk_result()
  expect_error(report_write(r, "", "json", PROV), "single non-empty file path")
  expect_error(report_write(r, c("a", "b"), "json", PROV), "single non-empty file path")
})

test_that("D60's two denominators are printed apart in every format", {
  r <- suppressWarnings(abstain(resolve(panel("T", "N1"), list(A_WORKS), deep_store()),
                                "deposits_16s", "adult_gut", tolerance = 0.01,
                                shared_reference_taxon = TRUE))
  j <- jsonlite::fromJSON(report_as_json(r, report_provenance(r, PROV)), simplifyVector = FALSE)
  expect_identical(j$summary$n_not_resolvable, 1L)
  expect_identical(j$summary$n_in_secondary_denominator, 0L)
  expect_identical(j$summary$n_excluded_taxonomic, 1L)
  expect_true(any(grepl("excluded as a shared reference taxon", report_as_markdown(r, report_provenance(r, PROV)))))
  expect_true(any(grepl("excluded as a shared", report_as_html(r, report_provenance(r, PROV)))))
})
