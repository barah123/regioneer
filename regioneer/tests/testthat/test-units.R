# D11 enforced in code: every exported constructor sets a `unit` attribute naming its unit of
# analysis. This test is the A2.1 output contract.

constructors <- list(
  reference_store = list(
    build = function() reference_store(data.frame(
      species = "Sp a", isolate_group = "Sp a|S1", genome = "G1", seq = "ACGT",
      coords = "1-4", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
      retrieval_date = "2026-11-19", sequence_checksum = "abc", taxonomy_version = "GTDB r220")),
    unit = "label-16S copy"),
  panel = list(
    build = function() panel("Sp a", c("Sp b", "Sp c")),
    unit = "panel"),
  assay = list(
    build = function() assay("V4", "GTGYCAGCMGCCGCGGTAA", "GGACTACNVGGGTWTCTAAT"),
    unit = "assay"),
  observation = list(
    build = function() observation(data.frame(
      genome = "G1", copy_id = "c1", assay = "V4", insert = "ACGT",
      failure_code = NA_character_)),
    unit = "genome-copy-assay"),
  collision_table = list(
    build = function() collision_table(data.frame(
      haplotype = "h1", species = "Sp a", weight = 0.5)),
    unit = "haplotype"),
  resolvability = list(
    build = function() resolvability(data.frame(
      panel = "p1", assay = "V4", ceiling = 1, lower = 0.9,
      min_depth = 12L, mean_depth = 20, verdict = "resolvable")),
    unit = "panel-assay")
)

test_that("every constructor sets a unit attribute naming its unit of analysis", {
  for (nm in names(constructors)) {
    obj <- constructors[[nm]]$build()
    expect_false(is.na(unit_of(obj)), info = nm)
    expect_identical(unit_of(obj), constructors[[nm]]$unit, info = nm)
  }
})

test_that("every validator accepts its own constructor's output", {
  validators <- list(
    reference_store = validate_reference_store, panel = validate_panel,
    assay = validate_assay, observation = validate_observation,
    collision_table = validate_collision_table, resolvability = validate_resolvability)
  for (nm in names(validators)) {
    expect_silent(validators[[nm]](constructors[[nm]]$build()))
  }
})

test_that("set_unit rejects a non-string unit", {
  expect_error(set_unit(1, character(0)))
  expect_error(set_unit(1, NA_character_))
  expect_error(set_unit(1, c("a", "b")))
})

test_that("unit_of returns NA when no unit is attached", {
  expect_true(is.na(unit_of(data.frame(x = 1))))
})
