# A2.5 - haplotypes.R. Stage 2.3 rule 4 is the substance: a genome's 16S is a SET across its
# copies, and two species' copy sets can intersect even when their consensus sequences differ.
# Also covers the assay-dependent half of D2's two-part eligibility criterion.

mk_obs <- function(genome, copy_id, species, insert, assay = "V4", failure = NA_character_) {
  o <- observation(data.frame(genome = genome, copy_id = copy_id, assay = assay,
                              insert = insert, failure_code = failure,
                              stringsAsFactors = FALSE))
  o$species <- species
  o
}

# ---- rule 4: the set, not the consensus ---------------------------------------------------

test_that("two species collide on a shared copy even when their consensus differs", {
  # Sp A carries {x, x, y}; its most common copy is x.
  # Sp B carries {y, z, z}; its most common copy is z.
  # Consensus comparison says x vs z: no collision. The copy sets both contain y: collision.
  o <- mk_obs(genome = c("G1", "G1", "G1", "G2", "G2", "G2"),
              copy_id = c("c1", "c2", "c3", "c1", "c2", "c3"),
              species = c(rep("Sp A", 3), rep("Sp B", 3)),
              insert = c("x", "x", "y", "y", "z", "z"))
  cs <- copy_sets(o)
  expect_identical(nrow(cs), 2L)
  expect_true(copy_sets_intersect(cs$copy_set[1], cs$copy_set[2]))

  # the consensus-based answer, which rule 4 exists to prevent
  consensus <- function(v) names(sort(table(v), decreasing = TRUE))[1]
  expect_identical(consensus(c("x", "x", "y")), "x")
  expect_identical(consensus(c("y", "z", "z")), "z")
  expect_false(identical(consensus(c("x", "x", "y")), consensus(c("y", "z", "z"))))
})

test_that("the copy set keeps every distinct copy and is not collapsed to one", {
  o <- mk_obs("G1", c("c1", "c2", "c3", "c4"), "Sp A", c("a", "a", "b", "c"))
  cs <- copy_sets(o)
  expect_identical(cs$n_copies, 4L)
  expect_identical(cs$n_distinct_haplotypes, 3L)        # a, b, c - the duplicate a collapses
  expect_identical(length(strsplit(cs$copy_set, "|", fixed = TRUE)[[1]]), 3L)
})

test_that("non-intersecting copy sets are reported as such", {
  o <- mk_obs(c("G1", "G1", "G2", "G2"), c("c1", "c2", "c1", "c2"),
              c("Sp A", "Sp A", "Sp B", "Sp B"), c("a", "b", "c", "d"))
  cs <- copy_sets(o)
  expect_false(copy_sets_intersect(cs$copy_set[1], cs$copy_set[2]))
})

# ---- failures stay visible ------------------------------------------------------------------

test_that("a partly failed genome is visible as such, not as a genome with fewer copies", {
  o <- mk_obs("G1", c("c1", "c2", "c3"), "Sp A",
              c("a", NA, NA), failure = c(NA, "no_product", "insert_not_covered"))
  cs <- copy_sets(o)
  expect_identical(cs$n_copies, 3L)                      # all three counted
  expect_identical(cs$n_failed, 2L)                      # and the failures are named
  expect_identical(cs$n_amplified, 1L)
  expect_identical(cs$n_distinct_haplotypes, 1L)
})

test_that("a failure never reaches the keyer as an empty string", {
  expect_error(haplotype_hash(c("a", "")), "never keyed as an empty string")
  expect_error(haplotype_hash(c("a", NA)), "never keyed as an empty string")
})

test_that("an assay where nothing amplified is a result, not a data error", {
  o <- mk_obs("G1", "c1", "Sp A", NA, failure = "no_product")
  expect_error(haplotypes_extract(o), "This is a result, not an error")
})

# ---- keying is exact ---------------------------------------------------------------------

test_that("identical sequences key the same and different ones never collide", {
  expect_identical(haplotype_hash("ACGT"), haplotype_hash("ACGT"))
  expect_false(identical(haplotype_hash("ACGT"), haplotype_hash("ACGA")))
  # an anagram and a reordering must not collide: the key is the sequence itself
  expect_false(identical(haplotype_hash("ACGT"), haplotype_hash("TGCA")))
  expect_false(identical(haplotype_hash("AACG"), haplotype_hash("ACAG")))
  set.seed(3)
  s <- replicate(500, paste(sample(c("A","C","G","T"), 60, replace = TRUE), collapse = ""))
  s <- unique(s)
  expect_identical(length(unique(haplotype_hash(s))), length(s))   # no collisions at all
})

test_that("keying does not case-fold or reverse-complement", {
  expect_false(identical(haplotype_hash("acgt"), haplotype_hash("ACGT")))
  # ACGT is its own reverse complement, so it cannot test this. Use a sequence that is not a
  # palindrome: if keying silently reverse-complemented, these two would wrongly be one
  # haplotype, and an orientation error upstream would be hidden instead of surfaced.
  expect_identical(reverse_complement("AAGC"), "GCTT")
  expect_false(identical(haplotype_hash("AAGC"), haplotype_hash("GCTT")))
})

test_that("a palindromic sequence is still keyed as itself", {
  expect_identical(reverse_complement("ACGT"), "ACGT")   # genuinely self-complementary
  expect_identical(haplotype_hash("ACGT"), "ACGT")
})

# ---- the species view and D2's assay-dependent depth -------------------------------------

test_that("haplotypes are counted per species with their genome and isolate-group support", {
  store <- reference_store(data.frame(
    species = c("Sp A", "Sp A"), isolate_group = c("Sp A|S1", "Sp A|S2"),
    genome = c("G1", "G2"), seq = "ACGT", coords = "1-4", strand = "+",
    copy_id = "c1", provenance_tier = "A", source = "RefSeq", retrieval_date = "2026-11-23",
    sequence_checksum = "x", taxonomy_version = "v1", stringsAsFactors = FALSE))
  o <- mk_obs(c("G1", "G2"), c("c1", "c1"), c("Sp A", "Sp A"), c("a", "a"))
  h <- haplotypes_extract(o, store)
  expect_identical(nrow(h), 1L)                          # one shared haplotype
  expect_identical(h$n_genomes, 2L)
  expect_identical(h$n_isolate_groups, 2L)               # two independent isolates
  expect_identical(unit_of(h), "species-haplotype")
})

test_that("haplotype depth is assay-dependent, which is the point of D2", {
  # the same two genomes: distinguishable at V1V3, identical at V4
  o <- observation(data.frame(
    genome = c("G1", "G2", "G1", "G2"), copy_id = "c1",
    assay = c("V1V3", "V1V3", "V4", "V4"),
    insert = c("aaa", "bbb", "same", "same"),
    failure_code = NA_character_, stringsAsFactors = FALSE))
  o$species <- "Sp A"
  d <- haplotype_depth(haplotypes_extract(o))
  expect_identical(d[d$assay == "V1V3", ]$n_haplotypes, 2L)
  expect_identical(d[d$assay == "V4", ]$n_haplotypes, 1L)
  expect_identical(unit_of(d), "species-assay")
})

test_that("haplotype depth is a different quantity from isolate-group depth", {
  store <- reference_store(data.frame(
    species = "Sp A", isolate_group = paste0("Sp A|S", 1:5), genome = paste0("G", 1:5),
    seq = "ACGT", coords = "1-4", strand = "+", copy_id = "c1", provenance_tier = "A",
    source = "RefSeq", retrieval_date = "2026-11-23", sequence_checksum = "x",
    taxonomy_version = "v1", stringsAsFactors = FALSE))
  expect_identical(reference_depth(store)$depth, 5L)     # five independent isolates
  o <- mk_obs(paste0("G", 1:5), "c1", "Sp A", rep("same", 5))
  expect_identical(haplotype_depth(haplotypes_extract(o))$n_haplotypes, 1L)  # one haplotype
})
