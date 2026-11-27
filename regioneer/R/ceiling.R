#' Species-balanced weights
#'
#' Stage 2.3 rule 5. Half the weight goes to the target and half is divided equally across the
#' neighbour species, so neither the number of neighbours nor one over-sequenced species can
#' dominate. Within a species the weight is divided equally across that species' observations,
#' so a species with 300 deposits does not outvote one with 3.
#'
#' @param species Character vector, one entry per observation.
#' @param is_target Logical vector, one entry per observation.
#' @return A numeric vector of weights summing to 1, with `unit = "observation"`.
#' @export
balanced_weights <- function(species, is_target) {
  if (length(species) != length(is_target)) {
    cli::cli_abort("{.arg species} and {.arg is_target} must be the same length.")
  }
  if (!length(species)) cli::cli_abort("No observations.")
  is_target <- as.logical(is_target)
  if (anyNA(is_target)) cli::cli_abort("{.arg is_target} must not contain NA.")
  tsp <- unique(species[is_target])
  nsp <- unique(species[!is_target])
  if (!length(tsp)) cli::cli_abort("No target observations: the ceiling is undefined.")
  if (!length(nsp)) cli::cli_abort("No neighbour observations: the ceiling is undefined.")
  if (length(intersect(tsp, nsp))) {
    cli::cli_abort(c("Species {.val {intersect(tsp, nsp)}} is labelled both target and neighbour.",
                     "i" = "Contradictory labels are reported, never silently resolved."))
  }
  w <- numeric(length(species))
  for (s in tsp) {
    i <- species == s & is_target
    w[i] <- 0.5 / length(tsp) / sum(i)
  }
  for (s in nsp) {
    i <- species == s & !is_target
    w[i] <- 0.5 / length(nsp) / sum(i)
  }
  set_unit(w, "observation")
}

#' Ambiguity ceiling on one fold
#'
#' Protocol 11.3: for exact observed sequences `s` and classes `y` under weights `w(s, y)`,
#' the best deterministic sequence-only classifier achieves
#' `sum_s max_y w(s, y) / sum_s sum_y w(s, y)`.
#'
#' The ceiling falls below 1 only where two species share a byte-identical observed sequence.
#' No classifier can give two different answers to the same input, so a shared sequence costs
#' whichever species has the smaller weight on it.
#'
#' @param seqs Observed sequences, one per observation.
#' @param species Species labels, one per observation.
#' @param is_target Logical, one per observation.
#' @param weights Optional weights; [balanced_weights()] is used when absent.
#' @return A single number in `(0, 1]`, with `unit = "fold"`. It reaches 1 when no sequence is
#'   shared across the class boundary. Its floor is not 0.5 in general: with one neighbour
#'   species sharing everything the ceiling is 0.5, but with `k` neighbour species each
#'   sharing a distinct sequence with the target the ceiling falls towards `0.5 + 0.5/k`
#' @export
ceiling_one_fold <- function(seqs, species, is_target, weights = NULL) {
  if (length(unique(c(length(seqs), length(species), length(is_target)))) != 1L) {
    cli::cli_abort("{.arg seqs}, {.arg species} and {.arg is_target} must be the same length.")
  }
  if (anyNA(seqs) || any(!nzchar(as.character(seqs)))) {
    cli::cli_abort(c("A missing or empty observed sequence reached the ceiling.",
                     "i" = "An amplification failure is a failure code and is excluded before scoring, never passed in as an empty string."))
  }
  w <- if (is.null(weights)) balanced_weights(species, is_target) else weights
  cls <- ifelse(as.logical(is_target), "target", "neighbour")
  tot <- sum(w)
  if (tot <= 0) cli::cli_abort("Total weight is zero.")
  num <- sum(vapply(split(seq_along(seqs), as.character(seqs)), function(i) {
    max(tapply(w[i], cls[i], sum))
  }, numeric(1)))
  # Summing many small weights can land a hair above 1 in floating point. A ceiling above 1 is
  # meaningless and would let a downstream accuracy appear to exceed its own bound, so the
  # value is clamped. The tolerance is a floating-point guard, not a threshold: anything more
  # than a rounding error away from [0, 1] is a real error and is raised.
  v <- num / tot
  if (v > 1 + 1e-8 || v < -1e-8) {
    cli::cli_abort("Ceiling computed as {v}, outside [0, 1]. This is a bug, not a rounding error.")
  }
  set_unit(min(max(v, 0), 1), "fold")
}

#' Fold-matched ambiguity ceiling
#'
#' **The ceiling is computed per evaluation fold and then averaged. It is never pooled.**
#' Decision D1 and protocol 11.3.
#'
#' Pooling manufactures collisions that exist in no fold. The worked counterexample, which
#' this function is tested against: fold 1 holds target `a` against neighbour `b`, fold 2
#' holds target `c` against neighbour `a`. Within each fold every sequence is unambiguous, so
#' each fold's ceiling is 1.00 and the correct answer is 1.00. Pooled, sequence `a` carries
#' both a target and a neighbour label and the ceiling falls to 0.75 — a number that bounds
#' nothing, because no fold ever faced that collision. A pooled implementation makes every
#' ceiling downstream wrong, and nothing visibly fails.
#'
#' @param seqs Observed sequences.
#' @param species Species labels.
#' @param is_target Logical.
#' @param fold Fold assignment, one per observation.
#' @return A single number, with `unit = "fold"` and a `per_fold` attribute carrying each
#'   fold's own ceiling.
#' @export
ceiling_fold_matched <- function(seqs, species, is_target, fold) {
  if (length(fold) != length(seqs)) {
    cli::cli_abort("{.arg fold} must have one entry per observation.")
  }
  if (anyNA(fold)) cli::cli_abort("{.arg fold} must not contain NA: every observation belongs to a fold.")
  f <- as.character(fold)
  per <- vapply(sort(unique(f)), function(k) {
    i <- f == k
    as.numeric(ceiling_one_fold(seqs[i], species[i], is_target[i]))
  }, numeric(1))
  out <- set_unit(mean(per), "fold")
  attr(out, "per_fold") <- per
  out
}

#' Pooled ceiling, for description only
#'
#' Computes the ceiling over all observations at once, ignoring folds. **This quantity bounds
#' nothing** (D1, protocol 11.3). It is a descriptive property of the reference library and is
#' provided so the gap between it and [ceiling_fold_matched()] can be reported, not so it can
#' be quoted as a ceiling. The returned value carries `unit = "reference library"` rather than
#' `"fold"`, so it cannot be mistaken for a fold-matched ceiling in any downstream check.
#'
#' @inheritParams ceiling_one_fold
#' @return A single number, with `unit = "reference library"`.
#' @export
ceiling_pooled <- function(seqs, species, is_target) {
  it <- as.logical(is_target)
  if (!any(it) || !any(!it)) cli::cli_abort("Pooling needs both target and neighbour observations.")
  # Class-balanced weights are computed directly here rather than through balanced_weights(),
  # which refuses a species carrying both labels. Pooling across folds can genuinely produce
  # that contradiction - it is exactly what the counterexample demonstrates - and this
  # function exists to expose it, so the guard would defeat its purpose. The weights are the
  # same: half the total to each class, divided equally within the class.
  w <- ifelse(it, 0.5 / sum(it), 0.5 / sum(!it))
  cls <- ifelse(it, "target", "neighbour")
  num <- sum(vapply(split(seq_along(seqs), as.character(seqs)), function(i) {
    max(tapply(w[i], cls[i], sum))
  }, numeric(1)))
  set_unit(num / sum(w), "reference library")
}

#' Fraction of target observations sharing a sequence with a neighbour
#'
#' Protocol 11.3 requires this reported alongside the ceiling. It is the collision rate that
#' drives the ceiling down, stated directly rather than inferred from it.
#'
#' @inheritParams ceiling_one_fold
#' @return A single number, with `unit = "target observation"`.
#' @export
target_collision_fraction <- function(seqs, species, is_target) {
  it <- as.logical(is_target)
  nb <- unique(as.character(seqs)[!it])
  t_seqs <- as.character(seqs)[it]
  if (!length(t_seqs)) cli::cli_abort("No target observations.")
  set_unit(mean(t_seqs %in% nb), "target observation")
}

#' Cross-species collision table
#'
#' Protocol 11.3 requires collision tables alongside the ceiling. One row per observed
#' sequence that more than one species carries, with the species sharing it.
#'
#' @inheritParams ceiling_one_fold
#' @return A `data.table` of `sequence`, `n_species`, `species_sharing` and `n_observations`,
#'   with `unit = "haplotype"`.
#' @export
collision_detail <- function(seqs, species, is_target = NULL) {
  d <- data.table::data.table(sequence = as.character(seqs), species = as.character(species))
  agg <- d[, list(n_species = data.table::uniqueN(species),
                  species_sharing = paste(sort(unique(species)), collapse = "|"),
                  n_observations = .N), by = "sequence"]
  set_unit(agg[n_species > 1L][order(-n_species, sequence)], "haplotype")
}
