# A2.2 - references.R. Covers the Stage 2.4 classes that apply to this module:
# contradictory species labels, unknown taxa, missing metadata, output provenance, and the
# unit attribute. Stage 2.3 rules exercised here are rule 1 (exclusions are logged values,
# never silent drops), rule 4 (copy sets: intragenomic variants preserved, sequence
# deduplication separate from provenance deduplication) and rule 7 in part (orientation).

mk_copies <- function(n = 2, seq = strrep("ACGT", 350), strand = "+",
                      ssu = TRUE, chimera = FALSE, species = "Sp a", genome = "GCF_1.1") {
  data.frame(
    species = species, isolate_group = paste0(species, "|S1"), genome = genome,
    seq = seq, coords = "1-1400", strand = strand,
    copy_id = paste0("c", seq_len(n)), provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-19", sequence_checksum = "abc", taxonomy_version = "GTDB r220",
    ssu_annotation = ssu, chimera_flag = chimera, stringsAsFactors = FALSE)
}

mk_manifest <- function(path, declared = "Sp a", reconciled = "Sp a", biosample = "SAMN1") {
  m <- data.frame(
    accession = "GCF_1", accession_version = "GCF_1.1", biosample = biosample,
    isolate = "S1", assembly_level = "Complete Genome", source = "RefSeq",
    retrieval_date = "2026-11-19", declared_taxon = declared, reconciled_taxon = reconciled,
    taxonomy_version = "GTDB r220", quality_flags = "", genome_checksum = "abc",
    inclusion_reason = "target", stringsAsFactors = FALSE)
  utils::write.table(m, path, sep = "\t", row.names = FALSE, quote = FALSE)
  path
}

test_that("the store carries its unit and rejects a bad provenance_tier, strand or duplicate copy", {
  s <- reference_store(mk_copies())
  expect_identical(unit_of(s), "label-16S copy")
  expect_silent(validate_reference_store(s))

  bad <- mk_copies(); bad$provenance_tier <- "Z"
  expect_error(validate_reference_store(reference_store(bad)), "provenance_tier")

  bad2 <- mk_copies(); bad2$strand <- "?"
  expect_error(validate_reference_store(reference_store(bad2)), "strand")

  dup <- mk_copies(2); dup$copy_id <- c("c1", "c1")
  expect_error(validate_reference_store(reference_store(dup)), "Duplicate")
})

test_that("a shared reference taxon's copy is admitted once per label, not rejected as a duplicate (Q28)", {
  # D65: the SAME physical copy (genome + copy_id) legitimately appears under two labels when
  # the declared reference source holds one taxon for both. The key is (species, genome,
  # copy_id), so this is not a duplicate; a genuine duplicate still is, as the test above shows,
  # because there species is held fixed.
  shared <- mk_copies(2, species = c("Sp a", "Sp a_1"))
  shared$genome <- "GCF_1.1"; shared$copy_id <- c("c1", "c1")
  expect_silent(validate_reference_store(reference_store(shared)))

  d <- reference_depth(reference_store(shared))
  expect_identical(sort(d$species), sort(c("Sp a", "Sp a_1")))
  expect_true(all(d$depth == 1L))
})

test_that("missing metadata is refused, never filled in", {
  bad <- mk_copies(); bad$sequence_checksum <- ""
  expect_error(validate_reference_store(reference_store(bad)), "required on every row")
  bad2 <- mk_copies(); bad2$taxonomy_version <- NA_character_
  expect_error(validate_reference_store(reference_store(bad2)), "required on every row")
})

test_that("the manifest refuses blank required fields and duplicate accessions", {
  p <- tempfile(fileext = ".tsv")
  expect_identical(nrow(manifest_read(mk_manifest(p))), 1L)

  m <- utils::read.delim(mk_manifest(p)); m$genome_checksum <- ""
  utils::write.table(m, p, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_error(manifest_read(p), "blank required field")

  m2 <- utils::read.delim(mk_manifest(p)); m2 <- rbind(m2, m2)
  utils::write.table(m2, p, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_error(manifest_read(p), "Duplicate")

  expect_error(manifest_read(tempfile()), "not found")
})

test_that("every exclusion carries a logged reason and nothing is dropped silently", {
  short <- mk_copies(1, seq = strrep("A", 100))
  ambig <- mk_copies(1, seq = paste0(strrep("ACGT", 349), strrep("N", 4)))
  bados <- mk_copies(1, strand = "?")
  nossu <- mk_copies(1, ssu = FALSE)
  chim  <- mk_copies(1, chimera = TRUE)
  good  <- mk_copies(1)
  all_in <- do.call(rbind, Map(function(d, g) { d$genome <- g; d },
                               list(short, ambig, bados, nossu, chim, good),
                               paste0("GCF_", 1:6, ".1")))
  qc <- reference_qc(all_in)
  expect_identical(nrow(qc$passed), 1L)
  expect_identical(nrow(qc$excluded), 5L)
  expect_setequal(qc$excluded$exclusion_code,
    c("length_out_of_range", "unresolved_bases", "inconsistent_orientation",
      "implausible_ssu_annotation", "unresolved_chimera_flag"))
  expect_true(all(qc$excluded$exclusion_code %in% exclusion_codes()))
  expect_identical(nrow(qc$passed) + nrow(qc$excluded), nrow(all_in))
})

test_that("the audit names species the screen removed entirely", {
  keep <- mk_copies(1, species = "Sp a")
  drop <- mk_copies(1, species = "Sp b", ssu = FALSE); drop$genome <- "GCF_2.1"
  qc <- reference_qc(rbind(keep, drop))
  a <- exclusion_audit(qc$excluded, qc$passed)
  expect_identical(unit_of(a), "species")
  expect_true(a[a$species == "Sp b", ]$removed_entirely)
  expect_false(a[a$species == "Sp a", ]$removed_entirely)
})

test_that("depth counts isolate groups, not sequences", {
  d <- mk_copies(3)
  d$copy_id <- c("c1", "c2", "c3")        # three copies, one isolate group
  s <- reference_store(d)
  expect_identical(reference_depth(s)$depth, 1L)
  expect_identical(unit_of(reference_depth(s)), "species")
})

test_that("sequence deduplication keeps intragenomic variants (rule 4)", {
  d <- mk_copies(3)
  d$seq <- c(strrep("ACGT", 350), strrep("ACGT", 350), paste0(strrep("ACGT", 349), "ACGA"))
  out <- dedup_sequences(reference_store(d))
  expect_identical(nrow(out), 2L)                       # the variant survives
  expect_identical(sort(out$n_identical_copies), c(1L, 2L))
})

test_that("provenance deduplication flags redeposits and never deletes them", {
  p <- tempfile(fileext = ".tsv"); mk_manifest(p)
  m <- manifest_read(p)
  m2 <- rbind(m, m); m2$accession_version <- c("GCF_1.1", "GCF_1.2")
  out <- dedup_provenance(m2)
  expect_identical(nrow(out), 2L)                       # nothing deleted
  expect_true(all(out$redeposit))
  expect_identical(data.table::uniqueN(out$provenance_group), 1L)
})

test_that("a taxonomy conflict is recorded and flagged, never resolved", {
  p <- tempfile(fileext = ".tsv")
  cw <- taxonomy_crosswalk(manifest_read(mk_manifest(p, declared = "Sp a", reconciled = "Sp b")))
  expect_true(cw$conflict)
  expect_false(cw$ambiguous)
  expect_identical(cw$declared_taxon, "Sp a")           # both labels kept
  expect_identical(cw$reconciled_taxon, "Sp b")
  expect_identical(unit_of(cw), "genome")

  cw2 <- taxonomy_crosswalk(manifest_read(mk_manifest(p, reconciled = "")))
  expect_true(cw2$ambiguous)
})

test_that("references_build refuses a genome that is not in the manifest", {
  p <- tempfile(fileext = ".tsv"); mk_manifest(p)
  rogue <- mk_copies(1); rogue$genome <- "GCF_999.1"
  expect_error(references_build(p, rbind(mk_copies(1), rogue)), "absent from the manifest")
})

test_that("references_build returns the store with its exclusion log, audit and crosswalk", {
  p <- tempfile(fileext = ".tsv"); mk_manifest(p)
  bad <- mk_copies(1, seq = strrep("A", 50)); bad$copy_id <- "c9"
  res <- references_build(p, rbind(mk_copies(1), bad))
  expect_s3_class(res$store, "reference_store")
  expect_identical(unit_of(res$store), "label-16S copy")
  expect_identical(nrow(res$excluded), 1L)
  expect_identical(res$excluded$exclusion_code, "length_out_of_range")
  expect_true(all(c("conflict", "ambiguous") %in% names(res$crosswalk)))
  expect_true("provenance_group" %in% names(res$provenance))
})
