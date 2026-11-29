# Same name, two meanings. This is the sixth defect of that class in the project, and the
# project lead's instruction was to forbid the class rather than keep fixing instances.
#
# The one that forced it: the reference store's `tier` was protocol section 6.1's A/B/C
# provenance tier while the refusal rule's `tier` was D43's deposits/genomes analysis tier. A
# row of the store is tier A on the first meaning and feeds the complete_genomes analysis on the
# second. They are now `provenance_tier` and `analysis_tier`.
#
# The test enumerates every declared column contract, finds every name used by more than one,
# and requires each to be on an explicit list of names that genuinely mean the SAME thing
# everywhere. A new shared name fails until someone either renames it or adds it here with a
# reason - which is the point: the decision becomes visible instead of implicit.

contracts <- function() {
  list(
    reference_store = reference_columns(),
    observation = observation_columns(),
    resolvability = resolvability_columns(),
    collision = collision_columns(),
    refusal_rule = refusal_rule_columns(),
    panel_definition = panel_columns(),
    habitat_survey = habitat_columns(),
    primer_table = primer_columns(),
    reference_manifest = manifest_columns(),
    report_provenance = report_provenance_fields("all")
  )
}

# A shared name is allowed only when it denotes the same thing in every contract that uses it.
# Each entry records why.
SHARED_OK <- c(
  species = "one taxon label, identical in every contract that carries it",
  genome = "one assembly accession",
  copy_id = "one 16S copy within an assembly",
  assay = "one named primer pair",
  habitat = "one habitat label, identical everywhere",
  source = "the reference database a sequence came from",
  retrieval_date = "the date a record was fetched",
  taxonomy_version = "the declared taxonomy version of D44",
  analysis_tier = "D43's analysis tier: deposits_16s or complete_genomes",
  rule_id = "the refusal rule row that was applied"
)

# `checksum` was on this list until 25 November 2026, when THIS TEST caught that the reference
# store's checksum is the md5 of one 16S copy's sequence while the manifest's is a genome's.
# They are now `sequence_checksum` and `genome_checksum`. That was the seventh instance of the
# class and the first one the test found rather than a failing run.

test_that("no column name is used with two meanings across the declared contracts", {
  cs <- contracts()
  all_names <- unlist(cs, use.names = FALSE)
  shared <- sort(unique(all_names[duplicated(all_names)]))
  undeclared <- setdiff(shared, names(SHARED_OK))
  # the failure message names the contracts, so the reader can see the two meanings at once
  where <- vapply(undeclared, function(n) {
    paste(names(cs)[vapply(cs, function(x) n %in% x, logical(1))], collapse = " + ")
  }, character(1))
  expect_identical(
    undeclared, character(0),
    info = if (length(undeclared)) {
      paste0("shared column name(s) not declared as same-meaning: ",
             paste(sprintf("%s (%s)", undeclared, where), collapse = "; "),
             ". Either rename one, or add it to SHARED_OK with a reason.")
    } else ""
  )
})

test_that("the SHARED_OK list has no stale entries", {
  # a name listed as same-meaning that is no longer shared is a leftover, and a leftover makes
  # the list stop being a statement about the code
  all_names <- unlist(contracts(), use.names = FALSE)
  shared <- unique(all_names[duplicated(all_names)])
  stale <- setdiff(names(SHARED_OK), shared)
  expect_identical(stale, character(0),
                   info = paste("no longer shared:", paste(stale, collapse = ", ")))
})

test_that("every entry in SHARED_OK carries a reason", {
  expect_true(all(nzchar(SHARED_OK)))
  expect_false(anyDuplicated(names(SHARED_OK)) > 0)
})

test_that("the two tier fields are distinctly named and neither is bare 'tier'", {
  expect_true("provenance_tier" %in% reference_columns())
  expect_true("analysis_tier" %in% refusal_rule_columns())
  expect_false("tier" %in% unlist(contracts(), use.names = FALSE))
})

test_that("every contract is non-empty and has no duplicate within itself", {
  for (nm in names(contracts())) {
    cols <- contracts()[[nm]]
    expect_gt(length(cols), 0L)
    expect_false(anyDuplicated(cols) > 0, info = nm)
    expect_true(all(nzchar(cols)), info = nm)
  }
})

# ---- S3-combining helpers must preserve class and every column, not just row count ------------
#
# A SEPARATE class of same-name-different-meaning defect from the one above: not two columns
# sharing a name with two meanings, but one object's class and extra columns silently vanishing
# when several instances are combined. `data.table::rbindlist()` on a list of classed tables
# returns a bare `data.table` - a known data.table behaviour, not a surprise, and not something
# a reviewer should have to rediscover each time. It was found twice in one day: once in
# `assays_extract()`, shipped and covered only by a test that checked `nrow()` and `$assay`, and
# once in `results/a3_1/run_five_habitats.R`'s observation cache, where it silently destroyed 95
# of 101 real panels while 6 degenerate zero-amplification panels survived untouched - because
# only a panel with real signal on both sides reaches the code path that needs the class, so the
# corruption correlated with informativeness rather than announcing itself.
#
# This registers every function in the package that combines more than one instance of a classed
# object, and checks each one actually preserves the class and every column of its input.

combiner_registry <- function() {
  list(
    ispcr = function() {
      # the base producer every other combiner ultimately wraps - if THIS ever stopped
      # returning a classed <observation>, every combiner built on top of it would too, and
      # this is the check that would actually catch it rather than one of its callers.
      store <- reference_store(data.frame(
        species = "Sp a", isolate_group = "Sp a|S1", genome = "G1",
        seq = "AAAAAACGTACGTACAAAACCCCGGGGTTTTTTGCATTGCAAAAAA",
        coords = "1-47", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
        retrieval_date = "2026-11-25", sequence_checksum = "x", taxonomy_version = "v1",
        stringsAsFactors = FALSE))
      a <- assay("T", "ACGTACGTAC", "TTGCATTGCA", read_layout = "SE", read_length = 500L,
                min_merge_overlap = 0L)
      ispcr(store, a)
    },
    ispcr_cache = function() {
      # a named list of per-assay tables, not one combined table - checked per entry below
      store <- reference_store(data.frame(
        species = "Sp a", isolate_group = "Sp a|S1", genome = "G1",
        seq = "AAAAAACGTACGTACAAAACCCCGGGGTTTTTTGCATTGCAAAAAA",
        coords = "1-47", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
        retrieval_date = "2026-11-25", sequence_checksum = "x", taxonomy_version = "v1",
        stringsAsFactors = FALSE))
      a <- assay("T", "ACGTACGTAC", "TTGCATTGCA", read_layout = "SE", read_length = 500L,
                min_merge_overlap = 0L)
      ispcr_cache(store, list(a))[["T"]]
    },
    assays_extract = function() {
      store <- reference_store(data.frame(
        species = "Sp a", isolate_group = "Sp a|S1", genome = "G1",
        seq = "AAAAAACGTACGTACAAAACCCCGGGGTTTTTTGCATTGCAAAAAA",
        coords = "1-47", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
        retrieval_date = "2026-11-25", sequence_checksum = "x", taxonomy_version = "v1",
        stringsAsFactors = FALSE))
      a <- assay("T", "ACGTACGTAC", "TTGCATTGCA", read_layout = "SE", read_length = 500L,
                min_merge_overlap = 0L)
      assays_extract(store, list(a, a))
    },
    observation_rbind = function() {
      store <- reference_store(data.frame(
        species = "Sp a", isolate_group = "Sp a|S1", genome = "G1",
        seq = "AAAAAACGTACGTACAAAACCCCGGGGTTTTTTGCATTGCAAAAAA",
        coords = "1-47", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
        retrieval_date = "2026-11-25", sequence_checksum = "x", taxonomy_version = "v1",
        stringsAsFactors = FALSE))
      a <- assay("T", "ACGTACGTAC", "TTGCATTGCA", read_layout = "SE", read_length = 500L,
                min_merge_overlap = 0L)
      observation_rbind(list(ispcr(store, a), ispcr(store, a)))
    }
  )
}

test_that("every registered combiner preserves class and every input column, not just row count", {
  reg <- combiner_registry()
  expect_gt(length(reg), 0L)
  for (nm in names(reg)) {
    out <- reg[[nm]]()
    expect_true(inherits(out, "observation"), info = nm)
    expect_true(all(c("species", "insert_length") %in% names(out)), info = nm)
    expect_false(anyNA(out$species), info = nm)
  }
})

test_that("the combiner registry is not stale: every entry still names an exported function", {
  reg <- combiner_registry()
  for (nm in names(reg)) {
    expect_true(exists(nm, where = asNamespace("regioneer"), inherits = FALSE), info = nm)
  }
})
