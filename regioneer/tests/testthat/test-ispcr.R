# A2.4 - ispcr.R. The activity plan singles this module out: check by hand that degeneracies
# are expanded on both strands, that the reverse primer is reverse-complemented for template
# matching, and that primer-derived bases are removed before anything is scored.
#
# Stage 2.3 rules exercised: 1 (failures are values, never NA, never dropped), 2 (primer bases
# removed before scoring), 3 (overlap after primer removal and trimming; reject, never
# fabricate), 7 (both strands, degeneracies, reverse-complement, terminal 3' policy).

F_PRIMER <- "ACGTACGTAC"      # 10 nt
R_PRIMER <- "TTGCATTGCA"      # 10 nt, as it would be ordered, 5' to 3'
INSERT   <- "GGGGCCCCTTTTAAAAGGGGCCCC"   # 24 nt

mk_template <- function(insert = INSERT, pre = "AAAAA", post = "TTTTT") {
  paste0(pre, F_PRIMER, insert, reverse_complement(R_PRIMER), post)
}

mk_assay <- function(layout = "SE", read_length = 500L, overlap = 0L,
                     fwd = F_PRIMER, rev = R_PRIMER) {
  assay("T", fwd, rev, read_layout = layout, read_length = read_length,
        min_merge_overlap = overlap)
}

# ---- rule 2: primer-derived bases are removed -------------------------------------------

test_that("the insert excludes both primers and the amplicon length includes them", {
  r <- ispcr_one(mk_template(), mk_assay())
  expect_true(is.na(r$failure_code))
  expect_identical(r$insert, INSERT)                       # exactly the insert
  expect_identical(r$insert_length, nchar(INSERT))
  expect_identical(r$amplicon_length, nchar(INSERT) + 20L) # insert + both 10 nt primers
  expect_false(grepl(F_PRIMER, r$insert, fixed = TRUE))    # no forward primer bases
  expect_false(grepl(reverse_complement(R_PRIMER), r$insert, fixed = TRUE))
})

test_that("ispcr_one() records primer mismatches by position (protocol 8.2, Q29)", {
  r <- ispcr_one(mk_template(), mk_assay())
  expect_identical(r$forward_mismatch_positions, "")
  expect_identical(r$reverse_mismatch_positions, "")

  # One mismatch at the forward primer's own position 3 (1-based, 5'-to-3'), tolerated by
  # raising max_mismatch so the product is still accepted and a position can be reported.
  pre <- "AAAAA"
  fwd_mismatched <- F_PRIMER
  substr(fwd_mismatched, 3, 3) <- ifelse(substr(F_PRIMER, 3, 3) == "A", "C", "A")
  tpl <- paste0(pre, fwd_mismatched, INSERT, reverse_complement(R_PRIMER), "TTTTT")
  r2 <- ispcr_one(tpl, mk_assay(), max_mismatch = 1L)
  expect_true(is.na(r2$failure_code))
  expect_identical(r2$forward_mismatch_positions, "3")
  expect_identical(r2$reverse_mismatch_positions, "")

  # One mismatch at the reverse primer's own position 8 (1-based, 5'-to-3') - planted in the
  # template's revcomp-embedded region, at the position that corresponds to real position 8
  # after the end-swap mismatch_positions() applies for oligo_reverse_complemented = TRUE.
  rc <- reverse_complement(R_PRIMER)
  rc_mismatched <- rc
  mm_at_rc_pos <- nchar(R_PRIMER) - 8L + 1L     # = 3
  substr(rc_mismatched, mm_at_rc_pos, mm_at_rc_pos) <-
    ifelse(substr(rc, mm_at_rc_pos, mm_at_rc_pos) == "A", "C", "A")
  tpl3 <- paste0(pre, F_PRIMER, INSERT, rc_mismatched, "TTTTT")
  r3 <- ispcr_one(tpl3, mk_assay(), max_mismatch = 1L)
  expect_true(is.na(r3$failure_code))
  expect_identical(r3$forward_mismatch_positions, "")
  expect_identical(r3$reverse_mismatch_positions, "8")
})

test_that("the insert is the organism's sequence, not the experimenter's oligo", {
  # Same insert, a different primer pair: the scored insert must be identical. The flanks are
  # deliberately not homopolymers - a poly-G primer has a poly-C binding site, which matches at
  # many overlapping offsets inside a poly-C flank and is correctly reported as
  # multiple_products. That is a property of the fixture, not of the insert.
  f2 <- "GCTAGCTAGC"; r2 <- "ATCGATCGAT"
  tpl <- paste0("TA", f2, INSERT, reverse_complement(r2), "AT")
  r <- ispcr_one(tpl, mk_assay(fwd = f2, rev = r2))
  expect_true(is.na(r$failure_code))
  expect_identical(r$insert, INSERT)
})

test_that("overlapping binding sites in a repetitive flank are reported, not resolved", {
  # A poly-G reverse primer binds a poly-C run at every offset. Seven overlapping products is
  # a real ambiguity about where the product ends, and the engine must say so rather than
  # silently picking one.
  f2 <- "TTTTTTTTTT"; r2 <- "GGGGGGGGGG"
  tpl <- paste0("CC", f2, INSERT, reverse_complement(r2), "CCCCCC")
  r <- ispcr_one(tpl, mk_assay(fwd = f2, rev = r2))
  expect_identical(r$failure_code, "multiple_products")
  expect_gt(r$n_products, 1L)
  expect_true(is.na(r$insert))
})

# ---- rule 7: both strands and the reverse complement ------------------------------------

test_that("the reverse primer is reverse-complemented for template matching", {
  # the template carries the reverse-complement of R_PRIMER, which is what binds
  tpl <- mk_template()
  expect_true(grepl(reverse_complement(R_PRIMER), tpl, fixed = TRUE))
  expect_false(grepl(R_PRIMER, tpl, fixed = TRUE))
  expect_true(is.na(ispcr_one(tpl, mk_assay())$failure_code))

  # a template carrying the reverse primer as ordered, not its complement, must NOT amplify
  wrong <- paste0("AAAAA", F_PRIMER, INSERT, R_PRIMER, "TTTTT")
  expect_identical(ispcr_one(wrong, mk_assay())$failure_code, "no_product")
})

test_that("a degenerate primer binds every base it stands for, on both ends", {
  fwd <- "ACGTACGTAY"                                       # Y = C or T at the 3' end
  for (b in c("C", "T")) {
    f_site <- paste0("ACGTACGTA", b)
    tpl <- paste0("AAAAA", f_site, INSERT, reverse_complement(R_PRIMER), "TTTTT")
    expect_true(is.na(ispcr_one(tpl, mk_assay(fwd = fwd))$failure_code), info = b)
  }
  f_site <- paste0("ACGTACGTA", "G")                        # G is not in Y
  tpl <- paste0("AAAAA", f_site, INSERT, reverse_complement(R_PRIMER), "TTTTT")
  expect_identical(ispcr_one(tpl, mk_assay(fwd = fwd))$failure_code, "no_product")

  rev <- "TTGCATTGCR"                                       # R = A or G
  for (b in c("A", "G")) {
    site <- reverse_complement(paste0("TTGCATTGC", b))
    tpl <- paste0("AAAAA", F_PRIMER, INSERT, site, "TTTTT")
    expect_true(is.na(ispcr_one(tpl, mk_assay(rev = rev))$failure_code), info = b)
  }
})

test_that("the terminal 3' policy is applied to the primer's own 3' end", {
  p <- three_prime_policy(2, 0, basis = "test fixture, not a declared decision")
  # mismatch at the forward primer's 5' end: allowed by a 3'-only rule
  tpl5 <- paste0("AAAAA", paste0("G", substr(F_PRIMER, 2, 10)), INSERT,
                 reverse_complement(R_PRIMER), "TTTTT")
  expect_true(is.na(ispcr_one(tpl5, mk_assay(), max_mismatch = 1L, three_prime = p)$failure_code))
  # the same single mismatch at the 3' end: refused
  tpl3 <- paste0("AAAAA", paste0(substr(F_PRIMER, 1, 9), "G"), INSERT,
                 reverse_complement(R_PRIMER), "TTTTT")
  expect_identical(ispcr_one(tpl3, mk_assay(), max_mismatch = 1L, three_prime = p)$failure_code,
                   "no_product")
})

# ---- rule 1: every failure is a value --------------------------------------------------

test_that("no binding site gives no_product, never an empty insert", {
  r <- ispcr_one(strrep("GGGG", 50), mk_assay())
  expect_identical(r$failure_code, "no_product")
  expect_true(is.na(r$insert))
  expect_false(identical(r$insert, ""))
})

test_that("two valid products give multiple_products", {
  tpl <- paste0("AAAAA", F_PRIMER, INSERT, reverse_complement(R_PRIMER), "TTTTT",
                F_PRIMER, INSERT, reverse_complement(R_PRIMER), "TTTTT")
  r <- ispcr_one(tpl, mk_assay())
  expect_identical(r$failure_code, "multiple_products")
  expect_gt(r$n_products, 1L)
  expect_true(is.na(r$insert))
})

test_that("a product outside the permitted length gives ambiguous_length", {
  r <- ispcr_one(mk_template(), mk_assay(), min_len = 1000L, max_len = 2000L)
  expect_identical(r$failure_code, "ambiguous_length")
  expect_identical(r$amplicon_length, nchar(INSERT) + 20L)   # the measured length is reported
  expect_true(is.na(r$insert))
})

test_that("a reverse site upstream of the forward site is not a product", {
  tpl <- paste0("AAAAA", reverse_complement(R_PRIMER), INSERT, F_PRIMER, "TTTTT")
  expect_identical(ispcr_one(tpl, mk_assay())$failure_code, "no_product")
})

# ---- rule 3: overlap after trimming; reject, never fabricate ---------------------------

test_that("a single-end read shorter than the insert does not cover it", {
  expect_true(is.na(insert_covered(100L, mk_assay(read_length = 150L))))
  expect_identical(insert_covered(200L, mk_assay(read_length = 150L)), "insert_not_covered")
})

test_that("paired-end coverage needs a real overlap, computed after trimming", {
  a <- mk_assay(layout = "PE", read_length = 250L, overlap = 20L)
  expect_true(is.na(insert_covered(400L, a)))                 # overlap 100
  expect_identical(insert_covered(500L, a), "insert_not_covered")   # overlap 0
  expect_identical(insert_covered(481L, a), "insert_not_covered")   # overlap 19, just short
  expect_true(is.na(insert_covered(480L, a)))                       # overlap 20, just enough
  # trimming is applied before the overlap is computed
  expect_identical(insert_covered(480L, a, trim = 20L), "insert_not_covered")
})

test_that("an uncovered insert is rejected and its sequence withheld, never fabricated", {
  store <- reference_store(data.frame(
    species = "Sp a", isolate_group = "Sp a|S1", genome = "G1", seq = mk_template(),
    coords = "1-59", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-23", sequence_checksum = "x", taxonomy_version = "v1",
    stringsAsFactors = FALSE))
  a <- assay("T", F_PRIMER, R_PRIMER, read_layout = "PE", read_length = 10L,
             min_merge_overlap = 20L)
  o <- ispcr(store, a)
  expect_identical(o$failure_code, "insert_not_covered")
  expect_true(is.na(o$insert))
})

# ---- the store-level call ----------------------------------------------------------------

test_that("every copy produces exactly one row, amplified or not", {
  store <- reference_store(data.frame(
    species = c("Sp a", "Sp a", "Sp b"),
    isolate_group = c("Sp a|S1", "Sp a|S1", "Sp b|S2"),
    genome = c("G1", "G1", "G2"),
    seq = c(mk_template(), strrep("GGGG", 50), mk_template()),
    coords = "1-59", strand = "+", copy_id = c("c1", "c2", "c1"), provenance_tier = "A",
    source = "RefSeq", retrieval_date = "2026-11-23", sequence_checksum = "x",
    taxonomy_version = "v1", stringsAsFactors = FALSE))
  o <- ispcr(store, mk_assay())
  expect_identical(nrow(o), 3L)                 # nothing dropped
  expect_identical(unit_of(o), "genome-copy-assay")
  expect_silent(validate_observation(o))
  expect_identical(sum(is.na(o$failure_code)), 2L)
  expect_identical(o$failure_code[2], "no_product")

  s <- ispcr_summary(o)
  expect_identical(sum(s$n), 3L)
  expect_setequal(s$outcome, c("amplified", failure_codes()))   # zero counts still listed
  expect_identical(s[s$outcome == "amplified", ]$n, 2L)
})

test_that("assays_extract stacks every assay and keeps one row per copy per assay", {
  store <- reference_store(data.frame(
    species = "Sp a", isolate_group = "Sp a|S1", genome = "G1", seq = mk_template(),
    coords = "1-59", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-23", sequence_checksum = "x", taxonomy_version = "v1",
    stringsAsFactors = FALSE))
  o <- assays_extract(store, list(mk_assay(), assay("U", "GGGGGGGGGG", "CCCCCCCCCC")))
  expect_identical(nrow(o), 2L)
  expect_setequal(o$assay, c("T", "U"))
  expect_error(assays_extract(store, list()), "at least one")
})

test_that("assays_extract keeps its class and every column, not just row count", {
  # The bug this guards against stacked two classed <observation> tables with rbindlist(),
  # which silently drops the class, then re-applied observation() alone, which drops any
  # column outside observation_columns() rather than restoring it - losing `species` from
  # every call regardless of assay count. A test checking only nrow() and $assay, as the test
  # above does, cannot see this; found 25 November 2026 by tracing the same pattern elsewhere.
  store <- reference_store(data.frame(
    species = "Sp a", isolate_group = "Sp a|S1", genome = "G1", seq = mk_template(),
    coords = "1-59", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-23", sequence_checksum = "x", taxonomy_version = "v1",
    stringsAsFactors = FALSE))
  one  <- assays_extract(store, list(mk_assay()))
  many <- assays_extract(store, list(mk_assay(), assay("U", "GGGGGGGGGG", "CCCCCCCCCC")))
  for (o in list(one, many)) {
    expect_true(inherits(o, "observation"))
    expect_true(all(c("species", "insert_length", "amplicon_length", "n_products") %in% names(o)))
    expect_identical(unique(o$species), "Sp a")
  }
})
