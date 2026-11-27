# Stage 2.3 rule 1: failure codes are first-class values, never NA, never silently dropped.

test_that("the four failure codes are the permitted set", {
  expect_setequal(failure_codes(),
    c("no_product", "multiple_products", "ambiguous_length", "insert_not_covered"))
})

test_that("a row with neither an insert nor a failure code is rejected", {
  bad <- observation(data.frame(genome = "G1", copy_id = "c1", assay = "V4",
                                insert = NA_character_, failure_code = NA_character_))
  expect_error(validate_observation(bad), "never")
})

test_that("a row with both an insert and a failure code is rejected", {
  bad <- observation(data.frame(genome = "G1", copy_id = "c1", assay = "V4",
                                insert = "ACGT", failure_code = "no_product"))
  expect_error(validate_observation(bad), "both")
})

test_that("an unknown failure code is rejected", {
  bad <- observation(data.frame(genome = "G1", copy_id = "c1", assay = "V4",
                                insert = NA_character_, failure_code = "made_up"))
  expect_error(validate_observation(bad), "Unknown failure code")
})

test_that("each of the four codes is accepted", {
  for (fc in failure_codes()) {
    ok <- observation(data.frame(genome = "G1", copy_id = "c1", assay = "V4",
                                 insert = NA_character_, failure_code = fc))
    expect_silent(validate_observation(ok))
  }
})
