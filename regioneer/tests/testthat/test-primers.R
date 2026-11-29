# A2.3 - primers.R. Stage 2.4 classes covered here: IUPAC matching, long and degenerate primer
# handling, missing metadata, and the unit attribute. Stage 2.3 rule 7 is the substance:
# degeneracies expanded correctly, the reverse primer reverse-complemented, and an explicit
# terminal 3' policy. Rule 1 appears as: an unreadable oligo is reported, never skipped.

test_that("degeneracy is the product of the code sizes and needs no expansion", {
  expect_identical(iupac_degeneracy("ACGT"), 1)
  expect_identical(iupac_degeneracy("RYSW"), 16)          # 2^4
  expect_identical(iupac_degeneracy("NNN"), 64)           # 4^3
  expect_identical(iupac_degeneracy("BDHV"), 81)          # 3^4
  expect_gt(iupac_degeneracy(strrep("N", 40)), 1e20)      # safe on an absurd oligo
})

test_that("expansion is correct, complete and deterministic", {
  expect_identical(iupac_expand("ACGT"), "ACGT")
  expect_setequal(iupac_expand("R"), c("A", "G"))
  expect_setequal(iupac_expand("AY"), c("AC", "AT"))
  e <- iupac_expand("RYN")
  expect_identical(length(e), 16L)                        # 2*2*4
  expect_identical(length(unique(e)), 16L)
  expect_identical(e, sort(e))                            # deterministic order
  expect_true(all(nchar(e) == 3L))
  expect_true(all(grepl("^[ACGT]+$", e)))
  # the real V4 forward primer
  expect_identical(length(iupac_expand("GTGYCAGCMGCCGCGGTAA")), 4L)
})

test_that("an over-degenerate primer is refused, never silently truncated", {
  expect_error(iupac_expand(strrep("N", 15), max_expansions = 1e6), "above")
  expect_error(iupac_expand(strrep("N", 15), max_expansions = 1e6), "Nothing is truncated")
  expect_identical(length(iupac_expand(strrep("N", 5), max_expansions = 1e6)), 1024L)
})

test_that("an unreadable oligo is reported, never cleaned or skipped", {
  expect_error(iupac_expand("ACGU"), "non-IUPAC")         # RNA alphabet
  expect_error(iupac_expand("ACG-T"), "non-IUPAC")        # gap
  expect_error(iupac_expand("ACG T"), "non-IUPAC")        # space
  expect_error(iupac_expand(""), "non-empty")
  expect_error(iupac_expand(c("ACGT", "ACGT")), "single")
})

test_that("matching never expands and never treats an ambiguous template base as a match", {
  expect_true(iupac_matches("RY", "AC"))
  expect_true(iupac_matches("RY", "GT"))
  expect_false(iupac_matches("RY", "CA"))
  expect_false(iupac_matches("ACGT", "ACG"))              # length mismatch
  expect_error(iupac_matches("ACGT", "ACGN"), "never matched as a wildcard")
  expect_true(iupac_matches(strrep("N", 40), strrep("A", 40)))   # safe at huge degeneracy
})

test_that("the mismatch allowance counts positions, not bases", {
  expect_false(iupac_matches("ACGT", "ACGA"))
  expect_true(iupac_matches("ACGT", "ACGA", max_mismatch = 1L))
  expect_false(iupac_matches("ACGT", "AAAA", max_mismatch = 1L))
  expect_true(iupac_matches("ACGT", "AAAA", max_mismatch = 3L))
})

test_that("the 3' policy is required explicitly and is enforced on the 3' end only", {
  expect_error(three_prime_policy(), "requires")
  expect_error(three_prime_policy(3), "requires")
  expect_error(three_prime_policy(3, 0), "requires")      # basis is required too
  p <- three_prime_policy(3, 0, basis = "test fixture, not a declared decision")
  expect_identical(unit_of(p), "oligo position")

  # one mismatch at the 5' end passes the terminal rule; the same at the 3' end does not
  expect_true(iupac_matches("ACGTAC", "TCGTAC", max_mismatch = 1L, three_prime = p))
  expect_false(iupac_matches("ACGTAC", "ACGTAT", max_mismatch = 1L, three_prime = p))
  expect_error(iupac_matches("ACG", "ACG", three_prime = three_prime_policy(10, 0, "x")),
               "longer than the oligo")
})

test_that("oligo_reverse_complemented keeps the 3' policy on the real primer's 3' end (Q29)", {
  # Found 26 November 2026 verifying Q29 against real reference data: ispcr_one() passes the
  # REVERSE-COMPLEMENTED reverse primer into binding_sites()/iupac_matches(), so the generic
  # "tail of the oligo string" the 3' policy used unconditionally was checking the real
  # primer's 5' end, not its 3' end - the reverse of what the policy exists to encode. No run
  # anywhere in this project had ever supplied a non-NULL three_prime before this was found, so
  # nothing reported was affected; this pins the fix down directly rather than trusting it.
  p <- three_prime_policy(3, 0, basis = "test fixture, not a declared decision")
  rev_primer <- "AAAAAT"              # 3'-most base is the lone T
  rc <- reverse_complement(rev_primer)
  # rc's position 1 IS the real primer's 3'-most base (reverse-complementing swaps the ends).
  target_3prime_mm <- paste0(ifelse(substr(rc, 1, 1) == "A", "C", "A"), substr(rc, 2, 6))
  target_5prime_mm <- paste0(substr(rc, 1, 5), ifelse(substr(rc, 6, 6) == "A", "C", "A"))

  # Without the flag (old, buggy-equivalent default), the real 3'-end mismatch is wrongly
  # tolerated and the real 5'-end mismatch is wrongly blocked - the exact inversion that was
  # found. With the flag, it is the other way around, correctly.
  expect_true(iupac_matches(rc, target_3prime_mm, max_mismatch = 1L, three_prime = p,
                            oligo_reverse_complemented = FALSE))
  expect_false(iupac_matches(rc, target_3prime_mm, max_mismatch = 1L, three_prime = p,
                             oligo_reverse_complemented = TRUE))
  expect_false(iupac_matches(rc, target_5prime_mm, max_mismatch = 1L, three_prime = p,
                             oligo_reverse_complemented = FALSE))
  expect_true(iupac_matches(rc, target_5prime_mm, max_mismatch = 1L, three_prime = p,
                            oligo_reverse_complemented = TRUE))
})

test_that("mismatch_positions() reports the real primer's own 5'-to-3' coordinate (Q29, protocol 8.2)", {
  # Protocol section 8.2 requires primer mismatches recorded by position. Exact match: empty.
  expect_identical(mismatch_positions("ACGTACGTAC", "ACGTACGTAC"), integer(0))

  # One mismatch at position 3, oligo given as-is (not reverse-complemented): reported as 3.
  expect_identical(mismatch_positions("ACGTACGTAC", "ACCTACGTAC"), 3L)

  # The same physical mismatch, but `oligo` is a reverse complement of a 10-nt real primer: a
  # mismatch at revcomp position 3 is the real primer's position (10 - 3 + 1) = 8, mirroring
  # iupac_matches()'s own end-swap for oligo_reverse_complemented.
  rev <- "AAAAAAAAAT"                       # 10 nt, 3'-most base T
  rc  <- reverse_complement(rev)
  target <- rc
  substr(target, 3, 3) <- ifelse(substr(rc, 3, 3) == "A", "C", "A")
  expect_identical(mismatch_positions(rc, target, oligo_reverse_complemented = TRUE), 8L)

  # Two mismatches report both positions, sorted.
  expect_identical(mismatch_positions("ACGTACGTAC", "ACCTACCTAC"), c(3L, 7L))

  expect_error(mismatch_positions("ACGT", "ACG"), "same length")
})

test_that("ispcr_one() applies the 3' policy to the reverse primer's real 3' end (Q29)", {
  fwd <- "GGGGGGGGGG"
  rev <- "AAAAAAAAAAAAAAAAAAAT"      # 3'-most base is the lone T
  rc  <- reverse_complement(rev)
  insert <- "CCCCCCCCCC"
  tpl <- paste0(fwd, insert, rc)
  v <- assay("probe", fwd, rev, read_layout = "PE", read_length = 50L, min_merge_overlap = 5L)
  tp <- three_prime_policy(5L, 0L, "test fixture, not a declared decision")

  # a mismatch at the reverse primer's real 3' end must be caught by the policy...
  tpl_3p <- tpl
  i3 <- nchar(fwd) + nchar(insert) + 1L
  substr(tpl_3p, i3, i3) <- ifelse(substr(tpl, i3, i3) == "A", "C", "A")
  expect_identical(ispcr_one(tpl_3p, v, max_mismatch = 1L, three_prime = tp)$failure_code,
                   "no_product")

  # ...and a mismatch at its real 5' end must NOT be caught by a 3'-only policy.
  tpl_5p <- tpl
  i5 <- nchar(tpl)
  substr(tpl_5p, i5, i5) <- ifelse(substr(tpl, i5, i5) == "A", "C", "A")
  expect_true(is.na(ispcr_one(tpl_5p, v, max_mismatch = 1L, three_prime = tp)$failure_code))
})

test_that("reverse complement is IUPAC-aware and is its own inverse", {
  expect_identical(reverse_complement("ACGT"), "ACGT")
  expect_identical(reverse_complement("AAAA"), "TTTT")
  expect_identical(reverse_complement("R"), "Y")          # A,G -> T,C
  expect_identical(reverse_complement("W"), "W")          # A,T self-complementary
  expect_identical(reverse_complement("S"), "S")
  expect_identical(reverse_complement("N"), "N")
  expect_identical(reverse_complement("B"), "V")          # C,G,T -> G,C,A
  for (o in c("GTGYCAGCMGCCGCGGTAA", "GGACTACNVGGGTWTCTAAT", "AGAGTTTGATCMTGGCTCAG")) {
    expect_identical(reverse_complement(reverse_complement(o)), o)
  }
})

test_that("reverse complement preserves the set of sequences an oligo stands for", {
  rc_set <- sort(vapply(iupac_expand("RYS"), reverse_complement, character(1), USE.NAMES = FALSE))
  expect_setequal(rc_set, iupac_expand(reverse_complement("RYS")))
})

mk_primers <- function(path, name = c("515F", "806R"), seq = c("GTGYCAGCMGCCGCGGTAA", "GGACTACNVGGGTWTCTAAT")) {
  d <- data.frame(name = name, direction = c("F", "R"), sequence = seq,
                  citation = c("Parada 2016", "Apprill 2015"),
                  intended_domain = "bacteria", expected_span = "V4",
                  platform = "Illumina", stringsAsFactors = FALSE)
  utils::write.table(d, path, sep = "\t", row.names = FALSE, quote = FALSE)
  path
}

test_that("the primer table loads with its unit and a computed degeneracy", {
  p <- mk_primers(tempfile(fileext = ".tsv"))
  tbl <- primers_load(p)
  expect_identical(unit_of(tbl), "oligo")
  expect_identical(nrow(tbl), 2L)
  expect_identical(tbl$degeneracy, c(4, 24))              # 515F Y=2,M=2 -> 4; 806R N=4,V=3,W=2 -> 24
})

test_that("blank primer metadata is refused", {
  p <- mk_primers(tempfile(fileext = ".tsv"))
  d <- utils::read.delim(p); d$citation[1] <- ""
  utils::write.table(d, p, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_error(primers_load(p), "blank")
  expect_error(primers_load(p), "primary record")
})

test_that("one name mapping to two sequences is reported, not resolved", {
  p <- mk_primers(tempfile(fileext = ".tsv"), name = c("515F", "515F"),
                  seq = c("GTGYCAGCMGCCGCGGTAA", "GTGCCAGCMGCCGCGGTAA"))
  expect_error(primers_load(p), "more than one sequence")
  expect_error(primers_load(p), "not unique across variants")
})

test_that("a missing or empty primer table is refused", {
  expect_error(primers_load(tempfile()), "not found")
  p <- tempfile(fileext = ".tsv")
  utils::write.table(utils::read.delim(mk_primers(p))[0, ], p, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_error(primers_load(p), "no rows")
})
