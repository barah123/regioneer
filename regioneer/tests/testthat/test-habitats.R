# A4 - habitats.R. Parts 3, 4 and 5 of Stage 4: the panels suggest verb, the sensitivity
# output, and the open-panel rejection path. Parts 1 and 2 are blocked on OPEN_QUESTIONS Q9,
# so every function here takes the habitat table and the prevalence cut as inputs and chooses
# neither.

mk_habitats <- function(path = tempfile(fileext = ".tsv")) {
  d <- data.frame(
    habitat = c(rep("infant_gut", 4), rep("skin", 3)),
    species = c("Bifidobacterium longum", "Bifidobacterium breve",
                "Bifidobacterium bifidum", "Escherichia coli",
                "Cutibacterium acnes", "Staphylococcus epidermidis",
                "Staphylococcus hominis"),
    prevalence = c(0.90, 0.60, 0.20, 0.45, 0.95, 0.80, 0.30),
    n_samples = 200L, survey = "Example 2025", survey_doi = "10.0000/example",
    prevalence_definition = "fraction of samples with the species detected at all",
    taxonomy_version = "GTDB r220", retrieval_date = "2026-11-23",
    stringsAsFactors = FALSE)
  utils::write.table(d, path, sep = "\t", row.names = FALSE, quote = FALSE)
  path
}

F_P <- "ACGTACGTAC"; R_P <- "TTGCATTGCA"
mk_template <- function(insert) paste0("AAAAA", F_P, insert, reverse_complement(R_P), "TTTTT")
A <- assay("T", F_P, R_P, read_layout = "SE", read_length = 500L, min_merge_overlap = 0L)

mk_store <- function(species, insert) {
  reference_store(data.frame(
    species = species, isolate_group = paste0(species, "|S1"),
    genome = paste0("G", seq_along(species)),
    seq = vapply(insert, mk_template, character(1), USE.NAMES = FALSE),
    coords = "1-60", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-23", sequence_checksum = "x", taxonomy_version = "v1",
    stringsAsFactors = FALSE))
}

# ---- the threshold is never chosen here ----------------------------------------------------

test_that("every entry point refuses to run without an explicit prevalence cut", {
  h <- habitats_load(mk_habitats())
  expect_error(habitat_neighbours(h, "infant_gut", "Bifidobacterium longum"), "required")
  expect_error(habitat_neighbours(h, "infant_gut", "Bifidobacterium longum"), "OPEN_QUESTIONS Q9")
  expect_error(panels_suggest(h, "infant_gut", "Bifidobacterium longum"), "required")
  st <- mk_store("Bifidobacterium longum", "AAAA")
  expect_error(panel_sensitivity(panel("Bifidobacterium longum", "Bifidobacterium breve",
                                       habitat = "infant_gut"), h, store = st, asy = A),
               "required")
})

test_that("the cut used is carried on the result, not left implicit", {
  h <- habitats_load(mk_habitats())
  cand <- habitat_neighbours(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.5)
  expect_identical(attr(cand, "prevalence_cut"), 0.5)
  expect_identical(attr(cand, "habitat"), "infant_gut")
})

# ---- loading and provenance ------------------------------------------------------------------

test_that("the table loads with its unit and refuses missing provenance", {
  h <- habitats_load(mk_habitats())
  expect_identical(unit_of(h), "species-habitat")
  expect_identical(nrow(h), 7L)

  p <- mk_habitats(); d <- utils::read.delim(p); d$survey[1] <- ""
  utils::write.table(d, p, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_error(habitats_load(p), "cannot be audited")
})

test_that("a prevalence outside 0 to 1 is refused", {
  p <- mk_habitats(); d <- utils::read.delim(p); d$prevalence[1] <- 1.5
  utils::write.table(d, p, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_error(habitats_load(p), "between 0 and 1")
})

test_that("mixing prevalence definitions warns, because the numbers are not comparable", {
  p <- mk_habitats(); d <- utils::read.delim(p)
  d$prevalence_definition[1] <- "fraction of samples above 0.1 percent relative abundance"
  utils::write.table(d, p, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_warning(habitats_load(p), "not comparable")
})

# ---- the cut selects, and a sparse habitat is never filled from elsewhere -------------------

test_that("the cut selects the candidate set and the target is excluded from it", {
  h <- habitats_load(mk_habitats())
  c5 <- habitat_neighbours(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.5)
  expect_setequal(c5$species, c("Bifidobacterium breve"))        # breve 0.60 in, coli 0.45 out
  c4 <- habitat_neighbours(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.4)
  expect_setequal(c4$species, c("Bifidobacterium breve", "Escherichia coli"))
  expect_false("Bifidobacterium longum" %in% c4$species)         # the target is not its own neighbour
})

test_that("same_genus_only narrows to congeners and is off by default", {
  h <- habitats_load(mk_habitats())
  wide <- habitat_neighbours(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.4)
  narrow <- habitat_neighbours(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.4,
                               same_genus_only = TRUE)
  expect_true("Escherichia coli" %in% wide$species)
  expect_false("Escherichia coli" %in% narrow$species)
})

test_that("an unknown habitat is refused and never filled from another", {
  h <- habitats_load(mk_habitats())
  expect_error(habitat_neighbours(h, "lung", "X", prevalence = 0.1), "not in the table")
  expect_error(habitat_neighbours(h, "lung", "X", prevalence = 0.1), "never filled from another")
})

test_that("an empty neighbour set is a result, not something to work around", {
  h <- habitats_load(mk_habitats())
  expect_error(panels_suggest(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.99),
               "never filled from another habitat")
})

test_that("a target absent from the habitat warns but still returns candidates", {
  h <- habitats_load(mk_habitats())
  expect_warning(habitat_neighbours(h, "skin", "Bifidobacterium longum", prevalence = 0.5),
                 "unevidenced")
})

# ---- the suggested panel carries its evidence --------------------------------------------------

test_that("a suggested panel is labelled as such and carries why each member is there", {
  h <- habitats_load(mk_habitats())
  p <- panels_suggest(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.4)
  expect_s3_class(p, "panel")
  expect_identical(p$neighbour_source, "habitat_suggested")
  expect_identical(p$habitat, "infant_gut")
  expect_identical(unit_of(p), "panel")
  ev <- attr(p, "evidence")
  expect_identical(nrow(ev), length(p$neighbours))
  expect_true(all(c("prevalence", "survey", "survey_doi") %in% names(ev)))
  expect_identical(attr(p, "prevalence_cut"), 0.4)
})

test_that("a size cap records what it dropped instead of discarding it silently", {
  h <- habitats_load(mk_habitats())
  p <- panels_suggest(h, "infant_gut", "Bifidobacterium longum", prevalence = 0.1,
                      max_neighbours = 1L)
  expect_identical(length(p$neighbours), 1L)
  expect_identical(attr(p, "n_dropped_by_cap"), 2L)
  expect_identical(p$neighbours, "Bifidobacterium breve")        # the most prevalent kept
})

# ---- part 4: the sensitivity output, "the single most useful thing the tool says" -------------

test_that("an unlisted habitat species that collides with the target is named", {
  h <- habitats_load(mk_habitats())
  # the user declares only breve, but bifidum is in the habitat and shares the target's
  # exact sequence - the case the sensitivity output exists to catch
  st <- mk_store(c("Bifidobacterium longum", "Bifidobacterium breve", "Bifidobacterium bifidum"),
                 c("AAAACCCC", "GGGGTTTT", "AAAACCCC"))
  s <- panel_sensitivity(panel("Bifidobacterium longum", "Bifidobacterium breve",
                               habitat = "infant_gut"),
                         h, prevalence = 0.1, store = st, asy = A)
  expect_identical(unit_of(s), "species")
  expect_true("Bifidobacterium bifidum" %in% s$species)
  expect_true(s[s$species == "Bifidobacterium bifidum", ]$collides)
  expect_identical(s[s$species == "Bifidobacterium bifidum", ]$n_shared_haplotypes, 1L)
})

test_that("an unlisted species that does not collide is reported as harmless", {
  h <- habitats_load(mk_habitats())
  st <- mk_store(c("Bifidobacterium longum", "Bifidobacterium breve", "Bifidobacterium bifidum"),
                 c("AAAA", "CCCC", "GGGG"))
  s <- panel_sensitivity(panel("Bifidobacterium longum", "Bifidobacterium breve",
                               habitat = "infant_gut"),
                         h, prevalence = 0.1, store = st, asy = A)
  expect_false(any(s$collides))
})

test_that("an unlisted species missing from the reference store is flagged, not ignored", {
  h <- habitats_load(mk_habitats())
  st <- mk_store(c("Bifidobacterium longum", "Bifidobacterium breve"), c("AAAA", "CCCC"))
  s <- panel_sensitivity(panel("Bifidobacterium longum", "Bifidobacterium breve",
                               habitat = "infant_gut"),
                         h, prevalence = 0.1, store = st, asy = A)
  expect_false(s[s$species == "Bifidobacterium bifidum", ]$in_reference_store)
})

test_that("a panel with no declared habitat cannot be tested for sensitivity", {
  h <- habitats_load(mk_habitats())
  st <- mk_store("Bifidobacterium longum", "AAAA")
  expect_error(panel_sensitivity(panel("Bifidobacterium longum", "Bifidobacterium breve"),
                                 h, prevalence = 0.1, store = st, asy = A),
               "declares no habitat")
})

# ---- part 5: the open-panel case ----------------------------------------------------------------

test_that("a query matching nothing in the panel is correctly rejectable", {
  st <- mk_store(c("T", "N1"), c("AAAA", "CCCC"))
  r <- open_panel_rejection("GGGG", panel("T", "N1"), st, A)
  expect_identical(unit_of(r), "query sequence")
  expect_true(r$correctly_rejectable)
  expect_false(r$matches_a_member)
})

test_that("a query identical to a member cannot be rejected, and that is reported", {
  st <- mk_store(c("T", "N1"), c("AAAA", "CCCC"))
  r <- open_panel_rejection("AAAA", panel("T", "N1"), st, A)
  expect_false(r$correctly_rejectable)
  expect_true(r$matches_a_member)
  expect_identical(r$matched_members, "T")
})

test_that("several queries are each evaluated on their own", {
  st <- mk_store(c("T", "N1"), c("AAAA", "CCCC"))
  r <- open_panel_rejection(c("AAAA", "GGGG", "CCCC"), panel("T", "N1"), st, A)
  expect_identical(nrow(r), 3L)
  expect_identical(r$correctly_rejectable, c(FALSE, TRUE, FALSE))
})
