#' Panel depth at one assay
#'
#' Both depth statistics for every member of a panel, and the panel-level minimum and mean.
#' `min_depth` is taken across **all** members including the target, because a thinly sampled
#' neighbour hides exactly the haplotype that would collide with the target, so reliability is
#' set by the panel's worst member.
#'
#' @param pnl A [panel].
#' @param store A [reference_store].
#' @param haps Optional output of [haplotypes_extract()], to add assay-dependent haplotype
#'   depth alongside isolate-group depth (D2).
#' @return A `data.table` with one row per member, plus the panel minimum and mean, with
#'   `unit = "panel-member"`.
#' @export
panel_depth <- function(pnl, store, haps = NULL) {
  validate_panel(pnl)
  validate_reference_store(store)
  members <- c(pnl$target, pnl$neighbours)
  d <- reference_depth(store)
  out <- data.table::data.table(
    species = members,
    is_target = members == pnl$target,
    isolate_depth = vapply(members, function(s) {
      v <- d[d$species == s, ]$depth
      if (!length(v)) 0L else as.integer(v)
    }, integer(1)))
  if (!is.null(haps)) {
    h <- data.table::as.data.table(haps)
    out[, "haplotype_depth" := vapply(members, function(s) {
      v <- h[h$species == s, ]$n_haplotypes
      if (!length(v)) 0L else as.integer(sum(v))
    }, integer(1))]
  }
  set_unit(out[], "panel-member")
}

#' Resolve a panel against a set of assays
#'
#' The engine. For each (panel, assay) pair it reports the ambiguity ceiling, the collision
#' burden that produced it, both depth statistics, and a verdict.
#'
#' **Stage 2.3 rule 8: `min_depth` is recorded on every single output row**, including rows
#' where the assay failed outright, because the reader must always be able to see how thin the
#' evidence behind a verdict was. `target_depth` and `neighbour_depth` are carried alongside it
#' because the refusal rule keys on both separately (D49) and `min_depth` cannot distinguish a
#' thin target from a thin neighbour.
#'
#' The ceiling here is computed on the panel as a whole, which is a single fold. Where an
#' evaluation has several folds, use [ceiling_fold_matched()]: a pooled ceiling across folds
#' bounds nothing (D1).
#'
#' @param pnl A [panel].
#' @param assays A list of [assay] objects.
#' @param store A [reference_store].
#' @param lower_bound Optional function taking `min_depth` and returning a one-sided lower
#'   bound on the ceiling. Omitted when no calibrated bound is claimed.
#' @param observations Optional named list of pre-computed [observation] tables, one per assay
#'   name, as from [ispcr_cache()]. **A memoisation, not an alternative calculation.** [ispcr()]
#'   is row-wise over the store and its output carries `species`, so restricting a whole-store
#'   run to one panel's members gives exactly what running it on that subset would have given.
#'   Supplying it changes no result; `test-resolve.R` asserts the two agree row for row.
#'
#'   It exists because panels overlap. Measured on the A3.1 store, the 104 fully-referenced D53
#'   panels scan 128,187 sequences when each panel is run independently and 22,321 when each
#'   label is scanned once - **5.7x** - because, for instance, the five skin *Staphylococcus*
#'   panels have identical member sets and rescan the same 14,192 sequences five times.
#' @param ... Passed to [ispcr()].
#' @return A [resolvability] table, one row per assay.
#' @export
resolve <- function(pnl, assays, store, lower_bound = NULL, observations = NULL, ...) {
  validate_panel(pnl)
  validate_reference_store(store)
  if (!length(assays)) cli::cli_abort("{.arg assays} must contain at least one assay.")
  members <- c(pnl$target, pnl$neighbours)
  if (!is.null(observations)) {
    nm <- vapply(assays, function(a) a$name, character(1))
    if (!is.list(observations) || is.null(names(observations))) {
      cli::cli_abort("{.arg observations} must be a named list, one entry per assay name.")
    }
    absent <- setdiff(nm, names(observations))
    if (length(absent)) {
      cli::cli_abort(c("{.arg observations} has no entry for assay{?s}: {.val {absent}}.",
                       "i" = "A missing entry would silently become an unamplified panel."))
    }
    # Checked AT THE DOOR, not discovered deep inside collisions_build() on whichever panel
    # happens to be the first with real product on both sides. This is the third instance of
    # the same class of defect - a hand-built cache that looks right (same column names, same
    # row shape) but was never passed through observation()/ispcr() and so never got the
    # <observation> class - after assays_extract()'s own rbindlist and this project's
    # five-habitat runner. The first two were fixed by making the PRODUCERS preserve the class;
    # this closes the remaining gap by making the CONSUMER refuse an uncredentialled cache
    # immediately, naming which entry is wrong, rather than failing later with "Not an
    # <observation>" and no indication of where that object came from.
    bad_class <- nm[!vapply(nm, function(n) inherits(observations[[n]], "observation"), logical(1))]
    if (length(bad_class)) {
      cli::cli_abort(c(
        "{.arg observations} entr{?y/ies} for assay{?s} {.val {bad_class}} {?is/are} not {.cls observation} \\
         object{?s}.",
        "i" = "Build the cache with {.fn ispcr}, {.fn ispcr_cache}, or {.fn observation} - never a bare \\
               data.frame or data.table with the right-looking columns.",
        "i" = "A same-shaped object that skipped the constructor silently fails later, inside \\
               {.fn collisions_build}, with no indication of where it came from."))
    }
  }

  pd <- panel_depth(pnl, store)
  mn <- min(pd$isolate_depth)
  mu <- mean(pd$isolate_depth)

  # D49 keys refusal on two depths, not one: the target's own depth and the thinnest
  # neighbour's. `min_depth` above collapses them to a single worst-member figure, which cannot
  # tell the two apart, so both are carried as well. These are additional columns; the seven
  # required by `resolvability()` are unchanged.
  td <- as.integer(pd$isolate_depth[pd$is_target][1])
  nb <- pd$isolate_depth[!pd$is_target]
  nd <- if (length(nb)) as.integer(min(nb)) else NA_integer_

  rows <- lapply(assays, function(a) {
    validate_assay(a)
    obs <- if (is.null(observations)) {
      ispcr(store, a, ...)
    } else {
      # subset to this panel's members: ispcr() is row-wise, so this equals a fresh run on the
      # subset. An empty subset is an error rather than an unamplified panel, because it means
      # the cache was built on a store that does not cover this panel.
      cached <- observations[[a$name]]
      if (!"species" %in% names(cached)) {
        cli::cli_abort(c("Cached observations for assay {.val {a$name}} carry no {.field species} column.",
                         "i" = "Subsetting to a panel's members needs it. Build the cache with {.fn ispcr_cache}.",
                         "i" = "{.fn observation} keeps only its required columns and drops it."))
      }
      hit <- cached[data.table::as.data.table(cached)$species %in% members, ]
      if (!nrow(hit)) {
        cli::cli_abort(c("Cached observations for assay {.val {a$name}} cover none of this panel's members.",
                         "i" = "Members: {.val {members}}.",
                         "i" = "The cache was built on a store that does not cover this panel."))
      }
      # NOT re-wrapped with observation(): that keeps only observation_columns() and would drop
      # `species`, which the collision step needs. ispcr() itself returns the wider table.
      hit
    }
    ok <- data.table::as.data.table(obs)[is.na(failure_code)]
    n_fail <- nrow(obs) - nrow(ok)

    base <- list(panel = paste0(pnl$target, " +", length(pnl$neighbours)),
                 assay = a$name, min_depth = mn, mean_depth = mu,
                 target_depth = td, neighbour_depth = nd,
                 n_observations = nrow(obs), n_amplified = nrow(ok), n_failed = n_fail)

    if (!nrow(ok) || !any(ok$species == pnl$target) || !any(ok$species != pnl$target)) {
      # the assay produced nothing usable on one side: that is a result, with min_depth on it
      return(c(base, list(ceiling = NA_real_, lower = NA_real_,
                          collision_fraction = NA_real_, n_colliding_haplotypes = NA_integer_,
                          verdict = "insufficient_evidence",
                          basis = "assay produced no usable product on at least one side")))
    }
    ct <- suppressWarnings(collisions_build(obs, pnl, store))
    cl <- as.numeric(ceiling_from_collisions(ct, pnl$target))
    sh <- collisions_shared(ct, pnl$target)
    cf <- as.numeric(target_collision_fraction(ok$insert, ok$species,
                                               ok$species == pnl$target))
    lo <- if (is.null(lower_bound)) NA_real_ else as.numeric(lower_bound(mn))
    c(base, list(ceiling = cl, lower = lo, collision_fraction = cf,
                 n_colliding_haplotypes = nrow(sh),
                 verdict = NA_character_, basis = NA_character_))
  })

  out <- data.table::rbindlist(lapply(rows, as.data.frame), fill = TRUE)
  res <- resolvability(out[, c("panel", "assay", "ceiling", "lower", "min_depth",
                               "mean_depth", "verdict"), with = FALSE])
  for (f in setdiff(names(out), names(res))) res[[f]] <- out[[f]]
  if (anyNA(res$min_depth)) cli::cli_abort("min_depth missing on an output row (Stage 2.3 rule 8).")
  res
}

#' Tie-set of assays indistinguishable from the best
#'
#' D8: the output is a tie-set plus an abstention flag, never a rank. An assay joins the
#' tie-set when its ceiling is within `tolerance` of the best ceiling observed. A low regret
#' at a low hit rate means the choice rarely matters, which a tie-set states and a rank does
#' not.
#'
#' `tolerance` has **no default**: it is a threshold and must trace to a numbered decision.
#' D8 records 0.01 as the prespecified value.
#'
#' @param res A [resolvability] table.
#' @param tolerance Ceiling difference within which two assays are indistinguishable.
#' @return A character vector of assay names, with `unit = "assay"`.
#' @export
tie_set <- function(res, tolerance) {
  if (missing(tolerance)) {
    cli::cli_abort(c("{.arg tolerance} is required.",
                     "i" = "It is a threshold and traces to a numbered decision; D8 records 0.01."))
  }
  validate_resolvability(res)
  d <- data.table::as.data.table(res)
  usable <- d[!is.na(ceiling)]
  if (!nrow(usable)) return(set_unit(character(0), "assay"))
  best <- max(usable$ceiling)
  set_unit(usable[ceiling >= best - tolerance]$assay, "assay")
}

#' Recommend assays for a panel
#'
#' [resolve()] plus constraint filtering and the tie-set. Constraints are applied **before**
#' the tie-set is formed, so an assay the user cannot run never appears in the recommendation.
#'
#' @param pnl A [panel].
#' @param assays A list of [assay] objects.
#' @param store A [reference_store].
#' @param tolerance Tie tolerance; see [tie_set()].
#' @param feasible Optional character vector of assay names the user can actually run.
#' @param ... Passed to [resolve()].
#' @return A list of `resolvability`, `tie_set` and `n_excluded_by_constraints`.
#' @export
recommend <- function(pnl, assays, store, tolerance, feasible = NULL, ...) {
  if (missing(tolerance)) {
    cli::cli_abort(c("{.arg tolerance} is required.",
                     "i" = "It is a threshold and traces to a numbered decision; D8 records 0.01."))
  }
  n_excl <- 0L
  if (!is.null(feasible)) {
    nm <- vapply(assays, function(a) a$name, character(1))
    keep <- nm %in% feasible
    n_excl <- sum(!keep)
    assays <- assays[keep]
    if (!length(assays)) {
      cli::cli_abort(c("No assay in {.arg assays} is listed as feasible.",
                       "i" = "Constraint filtering removed every candidate; this is reported, not worked around."))
    }
  }
  res <- resolve(pnl, assays, store, ...)
  list(resolvability = res, tie_set = tie_set(res, tolerance),
       n_excluded_by_constraints = n_excl)
}
