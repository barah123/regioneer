#' Columns of a reference store
#'
#' `provenance_tier` is protocol section 6.1's A/B/C provenance tier, not D43's analysis tier.
#' The two were both called `tier` until 25 November 2026 and the collision caused a real
#' rejection. Every declared column contract is enumerated and checked for names used
#' with two meanings in the package's column-contract tests.
#'
#' @return A character vector of required column names.
#' @export
reference_columns <- function() {
  c("species", "isolate_group", "genome", "seq", "coords", "strand", "copy_id",
    "provenance_tier", "source", "retrieval_date", "sequence_checksum", "taxonomy_version")
}

#' Construct a reference store
#'
#' A `reference_store` holds species to isolate group to genome to 16S copies. One row is one
#' **(panel label, 16S copy)** pair, which is the unit of analysis.
#'
#' **Why the label is part of the unit, not just the copy (Q28, 26 November 2026).** D65 keeps
#' both labels of a shared reference taxon and requires the engine to reach such a panel and
#' return `not_resolvable` with a stated reason, rather than refusing the panel before it is
#' asked. That requires the *same* physical copy to appear once under each label - identical
#' accession, identical `copy_id`, two `species` values. A key of `(genome, copy_id)` alone
#' cannot admit that: it was measured to reject exactly those rows (90 duplicated pairs, 180
#' rows, all four D65-affected label pairs, 25-26 November 2026) before `resolve()` ever saw the
#' panel, which made D65's own abstention branch (`reason_class == "reference_taxon_shared"`,
#' already implemented in [abstain()]) structurally unreachable. Keying on `(species, genome,
#' copy_id)` instead was checked, not assumed, to cost nothing: `(species, genome, copy_id)` was
#' already unique everywhere in the A3.1 store, and the key is still unique *within* any single
#' label. [reference_depth()] groups by `species` already, so widening the key changes no depth
#' figure anywhere; it only lets a legitimately shared copy be stored twice, once per label it
#' was asked to represent.
#'
#' Implementation plan Stage 2.3 rule 4 applies here: a genome's 16S is a *set* across copies.
#' Genuine intragenomic variants are preserved, and sequence deduplication is kept separate
#' from biological provenance deduplication. See [dedup_sequences()] and [dedup_provenance()].
#'
#' @param copies A `data.table` or `data.frame` with one row per (label, 16S copy) pair and the
#'   columns listed in implementation plan Stage 2.2: `species`, `isolate_group`, `genome`,
#'   `seq`, `coords`, `strand`, `copy_id`, `provenance_tier`, `source`, `retrieval_date`,
#'   `sequence_checksum`, `taxonomy_version`.
#' @return An object of class `reference_store` with `unit = "label-16S copy"`.
#' @export
reference_store <- function(copies) {
  cols <- reference_columns()
  if (!is.data.frame(copies)) cli::cli_abort("{.arg copies} must be a data.frame or data.table.")
  missing <- setdiff(cols, names(copies))
  if (length(missing)) cli::cli_abort("{.arg copies} is missing column{?s}: {.field {missing}}.")
  out <- data.table::as.data.table(copies)[, cols, with = FALSE]
  data.table::setattr(out, "class", c("reference_store", class(out)))
  set_unit(out, "label-16S copy")
}

#' @describeIn reference_store Validate a reference store.
#' @param x A `reference_store`.
#' @export
validate_reference_store <- function(x) {
  if (!inherits(x, "reference_store")) cli::cli_abort("Not a {.cls reference_store}.")
  if (!identical(unit_of(x), "label-16S copy")) cli::cli_abort("Missing or wrong {.field unit} attribute.")
  if (!all(x$provenance_tier %in% c("A", "B", "C"))) {
    cli::cli_abort(c("{.field provenance_tier} must be one of A, B, C.",
                     "i" = "This is protocol section 6.1's provenance tier, not D43's {.field analysis_tier}."))
  }
  # (species, genome, copy_id), not (genome, copy_id) alone - Q28. A shared reference taxon
  # legitimately produces the same (genome, copy_id) under two labels (D65); the label is part
  # of what makes the row a row. A genuine duplicate within one label still collides on this
  # wider key, since species is then held fixed - the dup-detection test exercises exactly that.
  if (anyDuplicated(x[, c("species", "genome", "copy_id"), with = FALSE])) {
    cli::cli_abort("Duplicate species, genome and copy_id.")
  }
  if (!all(x$strand %in% c("+", "-"))) cli::cli_abort("{.field strand} must be + or -.")
  for (f in c("species", "isolate_group", "genome", "copy_id", "source", "retrieval_date",
              "sequence_checksum", "taxonomy_version")) {
    if (anyNA(x[[f]]) || any(!nzchar(as.character(x[[f]])))) {
      cli::cli_abort("{.field {f}} is required on every row; missing metadata is never filled in.")
    }
  }
  invisible(x)
}

#' @describeIn reference_store Print a reference store.
#' @param ... Unused.
#' @export
print.reference_store <- function(x, ...) {
  cli::cli_text("{.cls reference_store}  unit: {.val {unit_of(x)}}")
  cli::cli_text("{nrow(x)} copies  {data.table::uniqueN(x$genome)} genomes  \\
                 {data.table::uniqueN(x$isolate_group)} isolate groups  \\
                 {data.table::uniqueN(x$species)} species")
  invisible(x)
}

# ---- the manifest ------------------------------------------------------------------------

#' Required manifest columns
#'
#' Protocol section 6.2. Every genome carries its accession with version, the BioSample or
#' isolate link, assembly level, source, retrieval date, the declared and the reconciled taxon,
#' the taxonomy version, quality flags, a checksum, and the reason it was included.
#'
#' @return A character vector of required column names.
#' @export
manifest_columns <- function() {
  c("accession", "accession_version", "biosample", "isolate", "assembly_level", "source",
    "retrieval_date", "declared_taxon", "reconciled_taxon", "taxonomy_version",
    "quality_flags", "genome_checksum", "inclusion_reason")
}

#' Read and validate an accession manifest
#'
#' @param path Path to a tab-separated manifest.
#' @return A `data.table` with one row per genome and the columns of [manifest_columns()].
#' @export
manifest_read <- function(path) {
  if (!file.exists(path)) cli::cli_abort("Manifest not found: {.path {path}}.")
  m <- data.table::fread(path, sep = "\t", colClasses = "character", na.strings = NULL)
  missing <- setdiff(manifest_columns(), names(m))
  if (length(missing)) cli::cli_abort("Manifest is missing column{?s}: {.field {missing}}.")
  blank <- vapply(c("accession", "accession_version", "assembly_level", "source",
                    "retrieval_date", "declared_taxon", "taxonomy_version", "genome_checksum"),
                  function(f) any(!nzchar(m[[f]])), logical(1))
  if (any(blank)) {
    cli::cli_abort(c("Manifest has blank required field{?s}: {.field {names(blank)[blank]}}.",
                     "i" = "Missing metadata is reported, never imputed."))
  }
  if (anyDuplicated(m$accession_version)) cli::cli_abort("Duplicate {.field accession_version} in the manifest.")
  m[]
}

# ---- the QC screen -----------------------------------------------------------------------

#' Exclusion reason codes
#'
#' Protocol section 6.4. Exclusions are values with a stated reason, recorded in the exclusion
#' log, never silently dropped. This is Stage 2.3 rule 1 applied to the reference layer.
#'
#' @return A character vector of the permitted exclusion codes.
#' @export
exclusion_codes <- function() {
  c("length_out_of_range", "unresolved_bases", "inconsistent_orientation",
    "implausible_ssu_annotation", "unresolved_chimera_flag", "taxonomy_conflict")
}

#' Apply the section 6.4 quality screen
#'
#' Returns the passing copies and an exclusion log with one row per excluded copy and the code
#' that excluded it. Nothing is dropped without a logged reason, and the audit of which taxa
#' the screen removes is produced by [exclusion_audit()].
#'
#' @param copies A `data.frame` of candidate copies, with at least `seq`, `strand`,
#'   `ssu_annotation` and `chimera_flag` alongside the [reference_store] columns.
#' @param min_len,max_len Permitted observed length, in nucleotides.
#' @return A list with `passed`, a [reference_store], and `excluded`, a `data.table` carrying
#'   `exclusion_code`.
#' @export
reference_qc <- function(copies, min_len = 1200L, max_len = 1800L) {
  d <- data.table::as.data.table(copies)
  for (f in c("ssu_annotation", "chimera_flag")) {
    if (!f %in% names(d)) cli::cli_abort("{.arg copies} needs a {.field {f}} column for the section 6.4 screen.")
  }
  seqs <- toupper(as.character(d$seq))
  code <- rep(NA_character_, nrow(d))
  len <- nchar(seqs)
  code[is.na(code) & (len < min_len | len > max_len)] <- "length_out_of_range"
  code[is.na(code) & grepl("[^ACGT]", seqs)] <- "unresolved_bases"
  code[is.na(code) & !(as.character(d$strand) %in% c("+", "-"))] <- "inconsistent_orientation"
  code[is.na(code) & !isTRUE_vec(d$ssu_annotation)] <- "implausible_ssu_annotation"
  code[is.na(code) & isTRUE_vec(d$chimera_flag)] <- "unresolved_chimera_flag"
  keep <- is.na(code)
  excluded <- data.table::copy(d[!keep])
  if (nrow(excluded)) excluded[, "exclusion_code" := code[!keep]]
  list(passed = reference_store(d[keep]), excluded = excluded)
}

isTRUE_vec <- function(x) {
  if (is.logical(x)) return(!is.na(x) & x)
  tolower(as.character(x)) %in% c("true", "t", "yes", "1")
}

#' Audit which taxa the quality screen removed
#'
#' Protocol section 6.4 requires this audit, because a screen that removes whole taxa changes
#' what the evaluation is about.
#'
#' @param excluded The `excluded` element returned by [reference_qc()].
#' @param passed The `passed` element returned by [reference_qc()].
#' @return A `data.table` with one row per species, its excluded and retained counts, and
#'   whether the screen removed the species entirely.
#' @export
exclusion_audit <- function(excluded, passed) {
  ex <- data.table::as.data.table(excluded)
  pa <- data.table::as.data.table(passed)
  sp <- union(unique(as.character(ex$species)), unique(as.character(pa$species)))
  out <- data.table::data.table(
    species = sp,
    n_excluded = vapply(sp, function(s) sum(as.character(ex$species) == s), integer(1)),
    n_retained = vapply(sp, function(s) sum(as.character(pa$species) == s), integer(1)))
  out[, "removed_entirely" := n_retained == 0L]
  set_unit(out[], "species")
}

# ---- depth, the quantity Stage 1 abstains on ----------------------------------------------

#' Isolate-group depth per species
#'
#' The depth unit used throughout Stage 1 and by the abstention rule: the number of distinct
#' isolate groups a species has, not the number of sequences.
#'
#' @param store A [reference_store].
#' @return A `data.table` of `species` and `depth`, with `unit = "species"`.
#' @export
reference_depth <- function(store) {
  validate_reference_store(store)
  d <- data.table::as.data.table(store)[, list(depth = data.table::uniqueN(isolate_group)),
                                        by = "species"]
  set_unit(d[], "species")
}

# ---- deduplication, kept in two separate senses -------------------------------------------

#' Deduplicate identical sequences within a genome
#'
#' Collapses byte-identical copies within the same genome, keeping the count. This is a
#' sequence-level operation and it does **not** merge biological provenance. Stage 2.3 rule 4:
#' genuine intragenomic variants are preserved, so two different copies in one genome remain
#' two rows.
#'
#' @param store A [reference_store].
#' @return A [reference_store] with an added `n_identical_copies` column.
#' @export
dedup_sequences <- function(store) {
  validate_reference_store(store)
  d <- data.table::as.data.table(store)
  d[, "n_identical_copies" := .N, by = c("genome", "seq")]
  out <- d[!duplicated(d[, c("genome", "seq"), with = FALSE])]
  set_unit(structure(out, class = c("reference_store", class(data.table::data.table()))),
           "label-16S copy")
}

#' Deduplicate biological provenance
#'
#' Flags genomes that appear to be redeposits of the same isolate, by shared BioSample or
#' isolate key. It flags and never deletes, because a redeposit is evidence about the deposit
#' record, not about the organism.
#'
#' @param manifest A manifest from [manifest_read()].
#' @return The manifest with an added `provenance_group` column and a `redeposit` flag.
#' @export
dedup_provenance <- function(manifest) {
  m <- data.table::as.data.table(manifest)
  key <- ifelse(nzchar(m$biosample), m$biosample,
                ifelse(nzchar(m$isolate), paste0("isolate:", m$isolate),
                       paste0("acc:", m$accession_version)))
  m[, "provenance_group" := key]
  m[, "redeposit" := .N > 1L, by = "provenance_group"]
  m[]
}

# ---- taxonomy ------------------------------------------------------------------------------

#' Build a taxonomy crosswalk, recording conflicts rather than resolving them
#'
#' A3's standing instruction: never resolve a taxonomy disagreement in whichever direction
#' improves a downstream number. Both labels are recorded and the conflict is flagged.
#' Ambiguous labels are excluded from supervised primary analyses and retained in the audit.
#'
#' @param manifest A manifest from [manifest_read()].
#' @return A `data.table` with one row per accession, both labels, a `conflict` flag and an
#'   `ambiguous` flag, with `unit = "genome"`.
#' @export
taxonomy_crosswalk <- function(manifest) {
  m <- data.table::as.data.table(manifest)
  out <- m[, c("accession_version", "declared_taxon", "reconciled_taxon",
               "taxonomy_version"), with = FALSE]
  out[, "conflict" := nzchar(reconciled_taxon) & declared_taxon != reconciled_taxon]
  out[, "ambiguous" := !nzchar(reconciled_taxon)]
  set_unit(out[], "genome")
}

# ---- the build verb -------------------------------------------------------------------------

#' Build a reference store from an accession manifest
#'
#' Reads the manifest, applies the section 6.4 screen, builds the store, and returns the
#' exclusion log, the screen audit and the taxonomy crosswalk alongside it. Sequence retrieval
#' and 16S extraction are Stage 3 work and are supplied through `copies`, not performed here.
#'
#' @param manifest Path to the accession manifest, per protocol section 6.2.
#' @param copies A `data.frame` of candidate 16S copies for the genomes in the manifest.
#' @return A list with `store`, `excluded`, `audit`, `crosswalk` and `provenance`.
#' @export
references_build <- function(manifest, copies) {
  m <- manifest_read(manifest)
  qc <- reference_qc(copies)
  known <- unique(c(m$accession_version, m$accession))
  unknown <- setdiff(unique(as.character(data.table::as.data.table(qc$passed)$genome)), known)
  if (length(unknown)) {
    cli::cli_abort(c("{length(unknown)} genome{?s} in {.arg copies} are absent from the manifest.",
                     "i" = "Unknown taxa and unmanifested genomes are reported, never admitted."))
  }
  list(store = qc$passed,
       excluded = qc$excluded,
       audit = exclusion_audit(qc$excluded, qc$passed),
       crosswalk = taxonomy_crosswalk(m),
       provenance = dedup_provenance(m))
}
