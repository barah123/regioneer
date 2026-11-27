# A2.2 - panels_validate(), the gate a panel passes before it can be resolved. Two properties
# carry the design: the file is LONG FORM, one row per member with a role, so every member can
# be validated and counted individually; and the validator reports EVERY problem it finds, so a
# file with four faults is one bad file rather than four separate trips.

F_P <- "ACGTACGTAC"; R_P <- "TTGCATTGCA"

ok_rows <- function() data.frame(
  panel_id = c("P1", "P1", "P1", "P2", "P2"),
  species = c("T", "N1", "N2", "T2", "N3"),
  role = c("target", "neighbour", "neighbour", "target", "neighbour"),
  habitat = c(rep("adult_gut", 3), rep("skin", 2)),
  neighbour_source = "declared", stringsAsFactors = FALSE)

mk_store <- function(species) reference_store(data.frame(
  species = species, isolate_group = paste0(species, "|S1"),
  genome = paste0("G", seq_along(species)),
  seq = paste0("AAAAA", F_P, "AAAACCCCGGGGTTTT", reverse_complement(R_P), "TTTTT"),
  coords = "1-60", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
  retrieval_date = "2026-11-25", sequence_checksum = "x", taxonomy_version = "v1",
  stringsAsFactors = FALSE))

tsv <- function(d) {
  p <- tempfile(fileext = ".tsv")
  utils::write.table(d, p, sep = "\t", row.names = FALSE, quote = FALSE)
  p
}

# ---- the form ---------------------------------------------------------------------------------

test_that("the file is long form, one row per member with a role", {
  expect_identical(panel_columns(),
                   c("panel_id", "species", "role", "habitat", "neighbour_source"))
  expect_setequal(panel_roles(), c("target", "neighbour"))
  # a wide file with a delimited neighbour column is refused, with the reason
  wide <- data.frame(panel_id = "P1", target = "T", neighbours = "N1;N2",
                     habitat = "adult_gut", neighbour_source = "declared")
  e <- expect_error(panels_validate(tsv(wide)), "missing column")
  expect_match(conditionMessage(e), "one row per panel member")
})

test_that("a valid file yields one panel per panel_id", {
  p <- panels_validate(ok_rows())
  expect_identical(names(p), c("P1", "P2"))
  expect_identical(unit_of(p), "panel")
  expect_s3_class(p$P1, "panel")
  expect_identical(p$P1$target, "T")
  expect_setequal(p$P1$neighbours, c("N1", "N2"))
  expect_identical(p$P1$habitat, "adult_gut")
  expect_identical(p$P2$target, "T2")
})

test_that("a path and a data.frame are both accepted", {
  a <- panels_validate(ok_rows())
  b <- panels_validate(tsv(ok_rows()))
  expect_identical(names(a), names(b))
  expect_identical(a$P1$neighbours, b$P1$neighbours)
})

test_that("an empty or missing file is refused", {
  expect_error(panels_validate(tempfile()), "not found")
  expect_error(panels_validate(ok_rows()[0, ]), "no rows")
  expect_error(panels_validate(42), "one file path")
})

test_that("a ragged row is refused rather than silently truncating the panel set", {
  p <- tsv(ok_rows())
  writeLines(c(readLines(p), "P3\tT3\ttarget"), p)   # short row
  # fread discards the short row with only a warning; the line-count guard is what catches it
  expect_error(suppressWarnings(panels_validate(p)), "ragged")
})

# ---- every problem, not the first -------------------------------------------------------------

test_that("all problems are reported together", {
  d <- ok_rows()
  d$role[2] <- "confuser"          # bad role
  d$species[3] <- "T"              # duplicate member in P1
  d$habitat[1] <- "oral"           # two habitats in P1
  e <- expect_error(panels_validate(d), "problems in the panel")
  m <- conditionMessage(e)
  expect_match(m, "confuser")
  expect_match(m, "more than once")
  expect_match(m, "2 values for habitat")
  expect_match(m, "not read again one fault at a time")
})

test_that("a panel needs exactly one target", {
  d <- ok_rows(); d$role[2] <- "target"
  expect_error(panels_validate(d), "has 2 target rows")
  d <- ok_rows(); d$role[1] <- "neighbour"
  expect_error(panels_validate(d), "has 0 target rows")
})

test_that("a panel with no neighbour poses no question and is refused", {
  d <- ok_rows()[c(1, 4, 5), ]
  expect_error(panels_validate(d), "no neighbour")
  expect_error(panels_validate(d), "poses no question")
})

test_that("a member listed twice cannot be its own confuser", {
  d <- ok_rows(); d$species[2] <- "T"
  expect_error(panels_validate(d), "more than once")
})

test_that("a blank required field is refused and names the row", {
  d <- ok_rows(); d$species[3] <- ""
  e <- expect_error(panels_validate(d), "blank species on row 3")
  expect_match(conditionMessage(e), "cannot be audited")
})

test_that("an unknown neighbour_source is refused", {
  d <- ok_rows(); d$neighbour_source[1:3] <- "guessed"
  expect_error(panels_validate(d), "permitted: declared, habitat_suggested")
})

# ---- reconciliation against the store ---------------------------------------------------------

test_that("with a store, per-member reference counts are attached", {
  st <- mk_store(c("T", "T", "N1", "N2", "T2", "N3"))
  p <- panels_validate(ok_rows(), st)
  expect_identical(p$P1$reference_counts[["T"]], 2L)
  expect_identical(p$P1$reference_counts[["N1"]], 1L)
  expect_setequal(names(p$P1$reference_counts), c("T", "N1", "N2"))
  validate_panel(p$P1)
})

test_that("a member with no reference sequence is reported", {
  st <- mk_store(c("T", "N1", "T2", "N3"))        # N2 absent
  e <- expect_error(panels_validate(ok_rows(), st), "no reference sequence")
  expect_match(conditionMessage(e), "'N2'")
})

test_that("D65's pair surfaces as a member with no reference, not as a merge", {
  # Micrococcus aloeverae and M. luteus are one taxon in the declared reference source, so a
  # store built from it carries one name. The validator surfaces that; it does not merge them -
  # that is D65's decision and it belongs to abstain().
  d <- data.frame(panel_id = "SKIN1",
                  species = c("Micrococcus luteus", "Micrococcus aloeverae"),
                  role = c("target", "neighbour"), habitat = "skin",
                  neighbour_source = "declared", stringsAsFactors = FALSE)
  st <- mk_store("Micrococcus luteus")
  e <- expect_error(panels_validate(d, st), "no reference sequence")
  expect_match(conditionMessage(e), "Micrococcus aloeverae")
})

test_that("without a store, counts are absent rather than zero", {
  p <- panels_validate(ok_rows())
  expect_null(p$P1$reference_counts)          # D66: an honest absence, not a count of zero
})

# ---- through the CLI --------------------------------------------------------------------------

test_that("panels validate runs through the CLI, with and without a store", {
  p <- tsv(ok_rows())
  out <- suppressMessages(cli_main(c("panels", "validate", "--panels", p)))
  expect_identical(names(out), c("P1", "P2"))
  st <- tempfile(fileext = ".tsv")
  utils::write.table(as.data.frame(mk_store(c("T", "N1", "N2", "T2", "N3"))), st,
                     sep = "\t", row.names = FALSE, quote = FALSE)
  out2 <- suppressMessages(cli_main(c("panels", "validate", "--panels", p, "--references", st)))
  expect_identical(out2$P1$reference_counts[["N1"]], 1L)
})

test_that("the CLI says when it did not reconcile, rather than implying it did", {
  p <- tsv(ok_rows())
  m <- capture.output(invisible(cli_main(c("panels", "validate", "--panels", p))),
                      type = "message")
  expect_true(any(grepl("not reconciled", paste(m, collapse = " "))))
})
