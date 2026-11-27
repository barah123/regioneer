# A2.6 - collisions.R. Stage 2.3 rule 5 is the substance: species-balanced weights, so that
# neither the number of neighbours nor one over-sequenced species dominates. Weights are taken
# at isolate-group level, because a genome's seven near-identical copies are one organism.

mk_store <- function(species, genome, isolate_group) {
  reference_store(data.frame(
    species = species, isolate_group = isolate_group, genome = genome,
    seq = "ACGT", coords = "1-4", strand = "+", copy_id = "c1", provenance_tier = "A",
    source = "RefSeq", retrieval_date = "2026-11-23", sequence_checksum = "x",
    taxonomy_version = "v1", stringsAsFactors = FALSE))
}

mk_obs <- function(genome, species, insert, copy_id = "c1", failure = NA_character_) {
  o <- observation(data.frame(genome = genome, copy_id = copy_id, assay = "V4",
                              insert = insert, failure_code = failure,
                              stringsAsFactors = FALSE))
  o$species <- species
  o
}

test_that("the target holds half the weight whatever the neighbour count", {
  for (k in 2:5) {
    sp <- c("T", paste0("N", seq_len(k)))
    g <- paste0("G", seq_along(sp))
    st <- mk_store(sp, g, paste0(sp, "|S1"))
    o <- mk_obs(g, sp, paste0("hap", seq_along(sp)))
    ct <- collisions_build(o, panel("T", paste0("N", seq_len(k))), st)
    expect_equal(sum(ct[ct$species == "T", ]$weight), 0.5, info = k)
    expect_equal(sum(ct$weight), 1, info = k)
  }
})

test_that("an over-sequenced neighbour cannot outvote a thin one", {
  sp <- c("T", rep("N1", 50), "N2")
  g <- paste0("G", seq_along(sp))
  st <- mk_store(sp, g, paste0(sp, "|S", seq_along(sp)))
  o <- mk_obs(g, sp, paste0("h", seq_along(sp)))
  ct <- collisions_build(o, panel("T", c("N1", "N2")), st)
  expect_equal(sum(ct[ct$species == "N1", ]$weight), 0.25)
  expect_equal(sum(ct[ct$species == "N2", ]$weight), 0.25)   # 50 genomes vs 1
})

test_that("a genome's repeated copies do not vote more than once", {
  # G1 has seven copies, five of them identical. Its isolate group gets one share.
  st <- reference_store(data.frame(
    species = c(rep("T", 7), "N1"), isolate_group = c(rep("T|S1", 7), "N1|S1"),
    genome = c(rep("G1", 7), "G2"), seq = "ACGT", coords = "1-4", strand = "+",
    copy_id = c(paste0("c", 1:7), "c1"), provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-23", sequence_checksum = "x", taxonomy_version = "v1",
    stringsAsFactors = FALSE))
  o <- mk_obs(c(rep("G1", 7), "G2"), c(rep("T", 7), "N1"),
              c(rep("hA", 5), "hB", "hC", "hN"), copy_id = c(paste0("c", 1:7), "c1"))
  ct <- collisions_build(o, panel("T", "N1"), st)
  expect_equal(sum(ct[ct$species == "T", ]$weight), 0.5)
  # three distinct haplotypes in one isolate group: the 0.5 splits three ways, not seven
  tw <- ct[ct$species == "T", ]$weight
  expect_identical(length(tw), 3L)
  expect_true(all(abs(tw - 0.5 / 3) < 1e-12))
})

test_that("two isolate groups of one species each get half that species' weight", {
  st <- mk_store(c("T", "T", "N1"), c("G1", "G2", "G3"), c("T|S1", "T|S2", "N1|S1"))
  o <- mk_obs(c("G1", "G2", "G3"), c("T", "T", "N1"), c("hA", "hB", "hN"))
  ct <- collisions_build(o, panel("T", "N1"), st)
  expect_true(all(abs(ct[ct$species == "T", ]$weight - 0.25) < 1e-12))
})

# ---- what counts as a collision -----------------------------------------------------------

test_that("a haplotype shared by target and neighbour is a collision", {
  st <- mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"))
  o <- mk_obs(c("G1", "G2"), c("T", "N1"), c("same", "same"))
  sh <- collisions_shared(collisions_build(o, panel("T", "N1"), st), "T")
  expect_identical(nrow(sh), 1L)
  expect_identical(sh$species_sharing, "N1|T")
  expect_equal(sh$weight_at_risk, 0.5)
})

test_that("a haplotype shared between two neighbours is not a collision for the target", {
  st <- mk_store(c("T", "N1", "N2"), c("G1", "G2", "G3"), c("T|S1", "N1|S1", "N2|S1"))
  o <- mk_obs(c("G1", "G2", "G3"), c("T", "N1", "N2"), c("hT", "shared", "shared"))
  ct <- collisions_build(o, panel("T", c("N1", "N2")), st)
  expect_identical(nrow(collisions_shared(ct, "T")), 0L)
  expect_equal(as.numeric(ceiling_from_collisions(ct, "T")), 1)   # costs the target nothing
})

test_that("the ceiling from collisions matches the direct computation", {
  st <- mk_store(c("T", "T", "N1", "N1"), paste0("G", 1:4),
                 c("T|S1", "T|S2", "N1|S1", "N1|S2"))
  o <- mk_obs(paste0("G", 1:4), c("T", "T", "N1", "N1"), c("a", "x", "a", "y"))
  ct <- collisions_build(o, panel("T", "N1"), st)
  from_ct <- as.numeric(ceiling_from_collisions(ct, "T"))
  direct <- as.numeric(ceiling_one_fold(c("a", "x", "a", "y"),
                                        c("T", "T", "N1", "N1"),
                                        c(TRUE, TRUE, FALSE, FALSE)))
  expect_equal(from_ct, direct)
  expect_equal(from_ct, 0.75)
})

test_that("total collision drives the ceiling to 0.5 with one neighbour", {
  st <- mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"))
  o <- mk_obs(c("G1", "G2"), c("T", "N1"), c("same", "same"))
  ct <- collisions_build(o, panel("T", "N1"), st)
  expect_equal(as.numeric(ceiling_from_collisions(ct, "T")), 0.5)
})

# ---- undeclared and absent members ----------------------------------------------------------

test_that("a species not declared in the panel is reported, not folded in", {
  st <- mk_store(c("T", "N1", "X"), paste0("G", 1:3), c("T|S1", "N1|S1", "X|S1"))
  o <- mk_obs(paste0("G", 1:3), c("T", "N1", "X"), c("a", "b", "c"))
  expect_error(collisions_build(o, panel("T", "N1"), st), "not declared in the panel")
  expect_error(collisions_build(o, panel("T", "N1"), st), "never folded into")
})

test_that("a declared member that amplified nothing is warned about, not ignored", {
  st <- mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"))
  o <- mk_obs(c("G1", "G2"), c("T", "N1"), c("a", "b"))
  expect_warning(collisions_build(o, panel("T", c("N1", "N2")), st), "contributed no amplified")
})

test_that("a panel with no amplified target or neighbour is refused", {
  st <- mk_store(c("T", "N1"), c("G1", "G2"), c("T|S1", "N1|S1"))
  o <- mk_obs(c("G1", "G2"), c("T", "N1"), c(NA, "b"),
              failure = c("no_product", NA))
  expect_error(suppressWarnings(collisions_build(o, panel("T", "N1"), st)),
               "target contributed no amplified")
})

test_that("the table rejects a duplicated haplotype-species pair", {
  bad <- collision_table(data.frame(haplotype = c("h", "h"), species = c("A", "A"),
                                    weight = c(0.5, 0.5)))
  expect_error(validate_collision_table(bad), "appears twice")
})

test_that("the table carries its unit and counts shared haplotypes on print", {
  ct <- collision_table(data.frame(haplotype = c("h1", "h1", "h2"),
                                   species = c("A", "B", "A"), weight = 1/3))
  expect_identical(unit_of(ct), "haplotype")
  expect_silent(validate_collision_table(ct))
  # cli writes to the message stream, not stdout, so the output is captured as messages
  msg <- paste(capture.output(print(ct), type = "message"), collapse = " ")
  expect_match(msg, "2 haplotypes")
  expect_match(msg, "1 shared by more than one species")
})
