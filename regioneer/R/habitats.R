#' Required columns of a habitat survey table
#'
#' One row is one species observed in one habitat, with the evidence behind it. Provenance is
#' per row, not per file, because a habitat's species list is normally assembled from several
#' surveys and the reader must be able to see which row came from where.
#'
#' @return A character vector of required column names.
#' @export
habitat_columns <- function() {
  c("habitat", "species", "prevalence", "n_samples", "survey", "survey_doi",
    "prevalence_definition", "taxonomy_version", "retrieval_date")
}

#' Load a habitat survey table
#'
#' **No prevalence threshold is applied here.** Membership of a neighbour set is decided by a
#' threshold that is a `DECISIONS.md` entry, and no such entry exists yet (OPEN_QUESTIONS Q9).
#' This function loads the evidence; [habitat_neighbours()] applies a threshold the caller
#' must supply explicitly.
#'
#' @param path Path to a tab-separated habitat survey table.
#' @return A `data.table` with the columns of [habitat_columns()], `unit = "species-habitat"`.
#' @export
habitats_load <- function(path) {
  if (!file.exists(path)) cli::cli_abort("Habitat table not found: {.path {path}}.")
  h <- data.table::fread(path, sep = "\t", na.strings = NULL)
  missing <- setdiff(habitat_columns(), names(h))
  if (length(missing)) cli::cli_abort("Habitat table is missing column{?s}: {.field {missing}}.")
  if (!nrow(h)) cli::cli_abort("Habitat table has no rows.")
  for (f in c("habitat", "species", "survey", "prevalence_definition", "taxonomy_version",
              "retrieval_date")) {
    if (any(!nzchar(as.character(h[[f]])))) {
      cli::cli_abort(c("Habitat table has a blank {.field {f}}.",
                       "i" = "A species list without its provenance cannot be audited and is refused."))
    }
  }
  p <- as.numeric(h$prevalence)
  if (anyNA(p) || any(p < 0 | p > 1)) {
    cli::cli_abort("{.field prevalence} must be a proportion between 0 and 1 on every row.")
  }
  defs <- unique(as.character(h$prevalence_definition))
  if (length(defs) > 1L) {
    cli::cli_warn(c("The table mixes {length(defs)} prevalence definitions: {.val {defs}}.",
                    "i" = "Prevalences computed under different definitions are not comparable and must not be thresholded together."))
  }
  set_unit(h[], "species-habitat")
}

#' Candidate neighbours for a target in a declared habitat
#'
#' Returns the species co-occurring with the target in that habitat at or above `prevalence`,
#' with the evidence for each attached.
#'
#' `prevalence` has **no default**. It is the threshold that defines neighbour membership and
#' A4's forbidden clause places it in `DECISIONS.md`; no entry currently sets it
#' (OPEN_QUESTIONS Q9). Supplying it here is the caller's declaration, not this function's
#' choice, and the value used is carried on the result.
#'
#' @param habitats A table from [habitats_load()].
#' @param habitat The habitat label.
#' @param target The target taxon.
#' @param prevalence Minimum prevalence for membership. Required.
#' @param same_genus_only Restrict candidates to the target's genus. Congeners are the usual
#'   confusers, but a habitat may contain confusable species from another genus, so this
#'   defaults to `FALSE` and widening is the conservative direction.
#' @return A `data.table` of candidates with their evidence, `unit = "species-habitat"`,
#'   carrying `prevalence_cut` and `habitat` attributes.
#' @export
habitat_neighbours <- function(habitats, habitat, target, prevalence,
                               same_genus_only = FALSE) {
  if (missing(prevalence)) {
    cli::cli_abort(c("{.arg prevalence} is required.",
                     "i" = "It is the threshold defining neighbour membership and belongs in DECISIONS.md; see OPEN_QUESTIONS Q9. This function will not choose it."))
  }
  h <- as.data.frame(habitats, stringsAsFactors = FALSE)
  want <- habitat
  if (!want %in% as.character(h$habitat)) {
    cli::cli_abort(c("Habitat {.val {want}} is not in the table.",
                     "i" = "Habitats present: {.val {sort(unique(as.character(h$habitat)))}}. A sparse habitat is never filled from another one."))
  }
  hh <- h[as.character(h$habitat) == want, , drop = FALSE]
  if (!target %in% as.character(hh$species)) {
    cli::cli_warn(c("Target {.val {target}} is not recorded in habitat {.val {habitat}}.",
                    "i" = "The candidate set is still returned, but the target's own presence in this habitat is unevidenced and that belongs in the report."))
  }
  keep <- as.character(hh$species) != target & as.numeric(hh$prevalence) >= prevalence
  cand <- hh[keep, , drop = FALSE]
  if (same_genus_only) {
    g <- strsplit(target, " ", fixed = TRUE)[[1]][1]
    cand <- cand[startsWith(as.character(cand$species), paste0(g, " ")), , drop = FALSE]
  }
  out <- data.table::as.data.table(cand[order(-as.numeric(cand$prevalence)), , drop = FALSE])
  attr(out, "prevalence_cut") <- prevalence
  attr(out, "habitat") <- habitat
  attr(out, "target") <- target
  set_unit(out, "species-habitat")
}

#' Suggest a panel from a declared habitat
#'
#' Builds a [panel] with `neighbour_source = "habitat_suggested"` and the prevalence evidence
#' attached, so a reader can see why each neighbour is there.
#'
#' @inheritParams habitat_neighbours
#' @param max_neighbours Optional cap on panel size. When set, the most prevalent are kept and
#'   the number dropped is recorded on the panel, never silently discarded.
#' @return A [panel] carrying an `evidence` attribute.
#' @export
panels_suggest <- function(habitats, habitat, target, prevalence, same_genus_only = FALSE,
                           max_neighbours = NULL) {
  cand <- habitat_neighbours(habitats, habitat, target, prevalence, same_genus_only)
  if (!nrow(cand)) {
    cli::cli_abort(c("No species in habitat {.val {habitat}} meets prevalence >= {prevalence}.",
                     "i" = "An empty neighbour set is a result: either the cut is too high for this habitat or the survey evidence is too thin. It is never filled from another habitat."))
  }
  n_dropped <- 0L
  if (!is.null(max_neighbours) && nrow(cand) > max_neighbours) {
    n_dropped <- nrow(cand) - max_neighbours
    cand <- cand[seq_len(max_neighbours)]
  }
  p <- panel(target, as.character(cand$species), habitat = habitat,
             neighbour_source = "habitat_suggested")
  attr(p, "evidence") <- cand
  attr(p, "prevalence_cut") <- prevalence
  attr(p, "n_dropped_by_cap") <- n_dropped
  p
}

#' Which unlisted congeners in this habitat would collide with the target
#'
#' Implementation plan Stage 4 part 4: *"given a user's declared panel, report which unlisted
#' congeners present in that habitat would collide at the chosen assay. This is the single most
#' useful thing the tool says."*
#'
#' A user who declares their own panel has usually missed something. This takes the declared
#' panel, finds the habitat species it omits, and reports which of those actually share an
#' observed sequence with the target at the chosen assay. A species that is missing but
#' distinguishable costs nothing; a species that is missing and colliding invalidates the
#' user's answer.
#'
#' @param pnl The user's declared [panel].
#' @param habitats A table from [habitats_load()].
#' @param prevalence Minimum prevalence for a species to count as present. Required.
#' @param store A [reference_store] covering the unlisted species.
#' @param asy An [assay].
#' @param ... Passed to [ispcr()].
#' @return A `data.table` with one row per unlisted habitat species, saying whether it
#'   collides, with `unit = "species"`.
#' @export
panel_sensitivity <- function(pnl, habitats, prevalence, store, asy, ...) {
  if (missing(prevalence)) {
    cli::cli_abort(c("{.arg prevalence} is required.",
                     "i" = "It is the threshold defining habitat presence; see OPEN_QUESTIONS Q9."))
  }
  validate_panel(pnl)
  validate_reference_store(store)
  validate_assay(asy)
  if (is.na(pnl$habitat)) {
    cli::cli_abort(c("The panel declares no habitat.",
                     "i" = "Sensitivity is relative to a habitat's species list; without one there is nothing to compare against."))
  }
  h <- as.data.frame(habitats, stringsAsFactors = FALSE)
  present <- h[as.character(h$habitat) == pnl$habitat &
                 as.numeric(h$prevalence) >= prevalence, , drop = FALSE]
  unlisted <- setdiff(as.character(present$species), c(pnl$target, pnl$neighbours))
  if (!length(unlisted)) {
    out <- data.table::data.table(species = character(0), prevalence = numeric(0),
                                  in_reference_store = logical(0), collides = logical(0),
                                  n_shared_haplotypes = integer(0))
    return(set_unit(out, "species"))
  }
  obs <- ispcr(store, asy, ...)
  d <- data.table::as.data.table(obs)[is.na(failure_code)]
  t_haps <- unique(haplotype_hash_safe(d$insert[d$species == pnl$target]))
  rows <- lapply(unlisted, function(sp) {
    hs <- unique(haplotype_hash_safe(d$insert[d$species == sp]))
    data.table::data.table(
      species = sp,
      prevalence = as.numeric(present$prevalence[present$species == sp][1]),
      in_reference_store = sp %in% as.character(data.table::as.data.table(store)$species),
      collides = length(intersect(hs, t_haps)) > 0L,
      n_shared_haplotypes = length(intersect(hs, t_haps)))
  })
  out <- data.table::rbindlist(rows)
  set_unit(out[order(-collides, -prevalence)], "species")
}

#' Evaluate rejection of an unlisted query
#'
#' Implementation plan Stage 4 part 5 and protocol section 4's open-panel case: a query may
#' come from a taxon nobody declared, and the tool must be able to say "not any of these"
#' rather than forcing it into the nearest declared species.
#'
#' A query is **correctly rejectable** when its observed sequence matches no declared panel
#' member. When it does match one, rejection is impossible on sequence evidence alone, and
#' that is reported rather than scored as an error of the method.
#'
#' @param query_seqs Observed sequences from the unlisted query organism.
#' @param pnl The declared [panel].
#' @param store A [reference_store] covering the panel.
#' @param asy An [assay].
#' @param ... Passed to [ispcr()].
#' @return A `data.table`, one row per query sequence, with `unit = "query sequence"`.
#' @export
open_panel_rejection <- function(query_seqs, pnl, store, asy, ...) {
  validate_panel(pnl)
  validate_reference_store(store)
  obs <- ispcr(store, asy, ...)
  d <- data.table::as.data.table(obs)[is.na(failure_code)]
  members <- c(pnl$target, pnl$neighbours)
  by_sp <- lapply(members, function(s) unique(haplotype_hash_safe(d$insert[d$species == s])))
  names(by_sp) <- members
  q <- haplotype_hash_safe(query_seqs)
  if (!length(q)) cli::cli_abort("No usable query sequence.")
  rows <- lapply(seq_along(q), function(i) {
    hit <- members[vapply(by_sp, function(v) q[i] %in% v, logical(1))]
    data.table::data.table(
      query_index = i,
      matches_a_member = length(hit) > 0L,
      matched_members = paste(hit, collapse = "|"),
      correctly_rejectable = length(hit) == 0L)
  })
  set_unit(data.table::rbindlist(rows), "query sequence")
}
