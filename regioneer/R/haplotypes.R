#' Key an observed sequence
#'
#' Haplotype identity is **byte identity** of the observed insert, after primer removal.
#'
#' The key is the sequence itself, not a digest. A digest would be shorter, but every hash
#' function admits collisions, and a collision here would silently merge two distinct
#' haplotypes into one and lower every ceiling computed from them. There is no cheap way to
#' notice that it happened. The sequence is its own key, so two haplotypes are the same exactly
#' when they are the same, and the question of hash collisions does not arise. A real digest
#' would need a new dependency, which requires an `OPEN_QUESTIONS.md` entry first.
#'
#' Sequences are keyed as given. They are **not** case-folded, reverse-complemented or trimmed
#' here: orientation is settled during in-silico PCR (Stage 2.3 rule 7), and silently
#' normalising at this stage would hide an orientation error rather than surface it.
#'
#' @param seqs Character vector of observed sequences.
#' @return A character vector of keys, one per input.
#' @export
haplotype_hash <- function(seqs) {
  s <- as.character(seqs)
  if (anyNA(s) || any(!nzchar(s))) {
    cli::cli_abort(c("A missing or empty sequence reached the haplotype keyer.",
                     "i" = "An amplification failure is a failure code and is excluded before keying, never keyed as an empty string."))
  }
  s
}

#' Copy sets per genome
#'
#' **Stage 2.3 rule 4.** A genome's 16S is a *set* across its copies, not a consensus. Two
#' species' copy sets can intersect even when their consensus sequences differ, so comparing
#' consensus sequences misses real collisions. This function builds the set and never collapses
#' it to a single representative.
#'
#' Rows carrying a failure code are excluded from the set and counted separately, so a genome
#' that partly failed to amplify is visible as such rather than appearing to have fewer copies.
#'
#' @param obs An [observation] table from [ispcr()].
#' @return A `data.table` with one row per genome: its copy set, the number of distinct
#'   haplotypes it carries, and how many of its copies failed. `unit = "genome-assay"`.
#' @export
copy_sets <- function(obs) {
  validate_observation(obs)
  d <- data.table::as.data.table(obs)
  if (!"species" %in% names(d)) cli::cli_abort("{.arg obs} needs a {.field species} column.")
  d[, "ok" := is.na(failure_code)]
  out <- d[, list(
    species = species[1],
    n_copies = .N,
    n_failed = sum(!ok),
    n_amplified = sum(ok),
    n_distinct_haplotypes = data.table::uniqueN(insert[ok]),
    copy_set = paste(sort(unique(haplotype_hash_safe(insert[ok]))), collapse = "|")
  ), by = c("genome", "assay")]
  set_unit(out[], "genome-assay")
}

haplotype_hash_safe <- function(x) {
  x <- x[!is.na(x) & nzchar(x)]
  if (!length(x)) return(character(0))
  haplotype_hash(x)
}

#' Do two copy sets intersect
#'
#' Set intersection, not consensus comparison. Two genomes collide when they share at least one
#' haplotype, even if most of their copies differ.
#'
#' @param a,b Copy sets as returned in the `copy_set` column of [copy_sets()].
#' @return `TRUE` when the sets share at least one haplotype.
#' @export
copy_sets_intersect <- function(a, b) {
  sa <- strsplit(as.character(a), "|", fixed = TRUE)[[1]]
  sb <- strsplit(as.character(b), "|", fixed = TRUE)[[1]]
  length(intersect(sa, sb)) > 0L
}

#' Haplotypes observed per species
#'
#' The species-level view of the copy sets: every distinct haplotype a species carries, with
#' how many genomes and isolate groups carry it. This is the input to the collision table.
#'
#' @param obs An [observation] table from [ispcr()].
#' @param store A [reference_store], used to attach isolate groups.
#' @return A `data.table` of `species`, `assay`, `haplotype`, `n_genomes` and
#'   `n_isolate_groups`, with `unit = "species-haplotype"`.
#' @export
haplotypes_extract <- function(obs, store = NULL) {
  validate_observation(obs)
  d <- data.table::as.data.table(obs)
  if (!"species" %in% names(d)) cli::cli_abort("{.arg obs} needs a {.field species} column.")
  d <- d[is.na(failure_code)]
  if (!nrow(d)) {
    cli::cli_abort(c("No observation amplified at this assay.",
                     "i" = "This is a result, not an error in the data: report it as such rather than treating the assay as untested."))
  }
  d[, "haplotype" := haplotype_hash(insert)]
  if (!is.null(store)) {
    validate_reference_store(store)
    ig <- unique(data.table::as.data.table(store)[, c("genome", "isolate_group"), with = FALSE])
    d <- merge(d, ig, by = "genome", all.x = TRUE)
  } else {
    d[, "isolate_group" := NA_character_]
  }
  out <- d[, list(n_genomes = data.table::uniqueN(genome),
                  n_isolate_groups = data.table::uniqueN(isolate_group)),
           by = c("species", "assay", "haplotype")]
  set_unit(out[order(species, assay, haplotype)], "species-haplotype")
}

#' Haplotype depth per species
#'
#' The **assay-dependent** half of the two-part eligibility criterion in D2: distinct observed
#' haplotypes per species at the evaluated assay. It is a different quantity from isolate-group
#' depth ([reference_depth()]), and a block may be eligible at one assay and ineligible at
#' another.
#'
#' @param haps The output of [haplotypes_extract()].
#' @return A `data.table` of `species`, `assay` and `n_haplotypes`, with
#'   `unit = "species-assay"`.
#' @export
haplotype_depth <- function(haps) {
  d <- data.table::as.data.table(haps)
  out <- d[, list(n_haplotypes = data.table::uniqueN(haplotype)), by = c("species", "assay")]
  set_unit(out[order(species, assay)], "species-assay")
}
