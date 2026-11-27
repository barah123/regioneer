#' Reason classes an abstention decision can assign
#'
#' Every row [abstain()] touches carries a `reason_class` as well as a verdict. The verdict says
#' what the tool concluded; the reason class says why, and the two are not interchangeable.
#'
#' The classes exist because D60 needs them. Its secondary tolerance governs **error among
#' refusals** — wrong `not_resolvable` verdicts over all *depth-based* `not_resolvable` verdicts —
#' and D65 requires taxonomic refusals to be excluded from that denominator rather than merely
#' counted apart from it. A verdict column alone cannot support that exclusion, because both kinds
#' of refusal read as `not_resolvable`.
#'
#' - `no_usable_product` — [resolve()] already found the assay produced nothing usable on at
#'   least one side. Not a depth decision and not a rule decision.
#' - `below_rule_depth` — the panel failed D61's depth gate on the target, the thinnest
#'   neighbour, or both.
#' - `neighbour_depth_unknown` — the neighbour depth is `NA`, so the gate cannot be evaluated.
#'   Treated as a failure to verify, never as a pass.
#' - `reference_taxon_shared` — D65. The declared reference source holds one taxon for two
#'   labels the prevalence source distinguishes, so `not_resolvable` is correct at that reference
#'   resolution and **cannot be wrong**. Excluded from D60's denominator.
#' - `ceiling_not_computable` — the depth gate passed but no ceiling exists to compare.
#' - `deficit_below_tolerance` — resolvable.
#' - `deficit_at_or_above_tolerance` — `not_resolvable` on the evidence. **This is the only
#'   class that enters D60's denominator.**
#'
#' @return A character vector of the permitted reason classes.
#' @export
abstain_reason_classes <- function() {
  c("no_usable_product", "below_rule_depth", "neighbour_depth_unknown",
    "reference_taxon_shared", "ceiling_not_computable", "deficit_below_tolerance",
    "deficit_at_or_above_tolerance")
}

#' Apply the abstention rule
#'
#' The rule itself lives in [refusal_rule()], shipped as a table in `inst/extdata` so it can be
#' hashed and read rather than inferred from branching code. This function applies it.
#'
#' @section What the rule does, and what it does not:
#'
#' Two gates, in order.
#'
#' 1. **The depth gate, D61.** Target depth and minimum neighbour depth are separate fields and
#'    both must be met. A single minimum would score a thin-target panel identically to a deep
#'    target with one thin neighbour, and D49 measured a 4x ratio of wrong-call rates between
#'    those cases. Failing either gives the row's `verdict_if_below`.
#' 2. **The deficit comparison.** A row that clears the gate is `resolvable` when its collision
#'    deficit `1 - ceiling` is below `tolerance`, and `not_resolvable` otherwise.
#'
#' **No margin is applied to the deficit, and that is a decision rather than an omission.** The
#' candidate bound forms A and A2 are margins on the unseen-mass estimator, and D57 descends that
#' estimator to Tier 2 of the D9 ladder. Neither form is adopted, so the comparison is against
#' the observed deficit alone. D50's finding travels with every verdict this function assigns:
#' the reference depth a panel needs varies 25-fold across taxa, the shipped rule does not read
#' that variation, and v1 reports it as a standing limitation.
#'
#' @section What the verdicts may and may not be said to guarantee:
#'
#' D59 declares D13's 10% a **per-depth** rate: no depth stratum the rule answers may exceed it.
#' Measured out of sample on 140 cells and 240,400 draws, error on the `resolvable` branch is
#' monotone decreasing in depth, from 9.80% at depth 13 to 0.50% at depth 125, so the rule's worst
#' answered depth is its own threshold.
#'
#' The sentence D59 requires is **"at the tolerance at its threshold depth, below it at every
#' greater depth"**. The sentence it forbids is "clears D13": at depth 13 the margin is 0.2 points
#' on an effective sample of order 140 independent cells, so the interval spans 10% and the result
#' is inconclusive. A threshold derived as the depth where error equals the tolerance will always
#' sit at the tolerance there, which is why 9.80% is the signature of a correctly derived
#' threshold rather than a defect.
#'
#' @section Refusals this function does not count against the secondary tolerance:
#'
#' D60's 25% is reported, not guaranteed, and its denominator is `deficit_at_or_above_tolerance`
#' alone. `in_secondary_denominator` marks exactly those rows. Over-refusal — a row the observed
#' data would have called correctly where the rule declined to answer — is a different quantity
#' with a different denominator and **no declared tolerance at all**; it is reported wherever
#' coverage is reported, and this function does not estimate it.
#'
#' @param res A [resolvability] table from [resolve()], carrying `target_depth` and
#'   `neighbour_depth`.
#' @param tier Reference tier, `"deposits_16s"` or `"complete_genomes"`. Required: the rule is
#'   keyed on it and there is no default tier.
#' @param habitat Habitat label. Required, for the same reason.
#' @param tolerance Collision-deficit tolerance. Required. It is a threshold and traces to a
#'   numbered decision; D28 records 0.01.
#' @param rules A rule table from [refusal_rule()].
#' @param shared_reference_taxon D65. Logical, length 1 or `nrow(res)`, marking rows whose panel
#'   contains two labels the declared reference source holds as one taxon. It must be supplied by
#'   the caller: a resolvability table records panel membership as a label, so this function
#'   cannot see taxid identity and will not infer it.
#' @param require_frozen When `TRUE`, stop unless [refusal_rule_frozen()] reports the rule frozen.
#'   Stage 7's locked evaluation passes `TRUE`. The default is `FALSE` with a warning, because
#'   D29 defers the freeze to the exit of Stage 6 and development must be able to run before then
#'   — but never by accident during evaluation.
#' @return The input table with `verdict` assigned on every row, plus `reason`, `reason_class`,
#'   `in_secondary_denominator`, `rule_id`, `rule_status` and `tolerance`.
#'   `unit = "panel-assay"`.
#' @seealso [refusal_rule()], [refusal_rule_frozen()], [abstain_reason_classes()]
#' @export
abstain <- function(res, tier, habitat, tolerance, rules = refusal_rule(),
                    shared_reference_taxon = FALSE, require_frozen = FALSE) {
  if (missing(tolerance)) {
    cli::cli_abort(c("{.arg tolerance} is required.",
                     "i" = "It is a threshold and traces to a numbered decision; D28 records 0.01."))
  }
  if (!is.numeric(tolerance) || length(tolerance) != 1L || is.na(tolerance) || tolerance <= 0) {
    cli::cli_abort("{.arg tolerance} must be a single positive number.")
  }
  if (missing(tier) || missing(habitat)) {
    cli::cli_abort(c("{.arg tier} and {.arg habitat} are both required.",
                     "i" = "The rule is keyed on the pair (D43); there is no default row."))
  }
  validate_resolvability(res)

  need <- c("target_depth", "neighbour_depth")
  absent <- setdiff(need, names(res))
  if (length(absent)) {
    cli::cli_abort(c("{.arg res} is missing column{?s}: {.field {absent}}.",
                     "i" = "D61 keys refusal on two depths; {.fn resolve} carries both.",
                     "i" = "{.field min_depth} cannot stand in: it collapses the two."))
  }

  hit <- refusal_rule_for(tier, habitat, rules)
  if (identical(hit$applicable[1], "no")) {
    cli::cli_abort(c(
      "Rule {.val {hit$rule_id[1]}} is marked {.field applicable = no} for tier {.val {tier}} in {.val {habitat}}.",
      "i" = "D43 records that this analysis is unavailable in this tier and habitat.",
      "i" = "Returning verdicts would imply a footprint the instrument does not have."
    ))
  }

  fr <- refusal_rule_frozen()
  if (!fr$frozen) {
    if (require_frozen) {
      cli::cli_abort(c("The refusal rule is not frozen.",
                       "x" = "{fr$reason}",
                       "i" = "D29 sets the freeze at the exit of Stage 6."))
    }
    cli::cli_warn(c(
      "Applying an unfrozen refusal rule.",
      "i" = "{fr$reason}",
      "i" = "Rule status on this row: {.val {hit$status[1]}}. D49 records that a fixed depth value is the wrong form.",
      "i" = "No verdict from this call may be used in a locked evaluation."
    ))
  }

  n <- nrow(res)
  st <- if (length(shared_reference_taxon) == 1L) {
    rep(shared_reference_taxon, n)
  } else {
    shared_reference_taxon
  }
  if (!is.logical(st) || length(st) != n || anyNA(st)) {
    cli::cli_abort(c(
      "{.arg shared_reference_taxon} must be logical, length 1 or {n}, with no {.val NA}.",
      "i" = "D65's cases are a property of the panel, so they are passed in rather than inferred."
    ))
  }

  tmin <- as.integer(hit$target_min_depth[1])
  nmin <- as.integer(hit$neighbour_min_depth[1])
  below <- hit$verdict_if_below[1]
  td <- as.integer(res$target_depth)
  nd <- as.integer(res$neighbour_depth)
  cl <- as.numeric(res$ceiling)
  prior <- res$verdict

  verdict <- character(n)
  rclass <- character(n)
  reason <- character(n)

  for (i in seq_len(n)) {
    if (!is.na(prior[i]) && identical(prior[i], "insufficient_evidence")) {
      # resolve() already concluded the assay gave nothing usable on one side. That is a result
      # about the assay, reached before any depth question, and the rule does not revisit it.
      verdict[i] <- "insufficient_evidence"
      rclass[i] <- "no_usable_product"
      reason[i] <- "the assay produced no usable product on at least one side"
    } else if (st[i]) {
      verdict[i] <- "not_resolvable"
      rclass[i] <- "reference_taxon_shared"
      reason[i] <- paste("the declared reference source holds one taxon for both labels,",
                         "so they cannot be told apart at that reference resolution (D65)")
    } else if (is.na(nd[i])) {
      verdict[i] <- below
      rclass[i] <- "neighbour_depth_unknown"
      reason[i] <- "the neighbour depth is unknown, so D61's gate cannot be evaluated"
    } else if (is.na(td[i])) {
      verdict[i] <- below
      rclass[i] <- "neighbour_depth_unknown"
      reason[i] <- "the target depth is unknown, so D61's gate cannot be evaluated"
    } else if (td[i] < tmin || nd[i] < nmin) {
      verdict[i] <- below
      rclass[i] <- "below_rule_depth"
      reason[i] <- sprintf(
        "target depth %d against %d and neighbour depth %d against %d: %s below rule %s",
        td[i], tmin, nd[i], nmin,
        if (td[i] < tmin && nd[i] < nmin) "both" else if (td[i] < tmin) "target" else "neighbour",
        hit$rule_id[1])
    } else if (is.na(cl[i])) {
      verdict[i] <- "insufficient_evidence"
      rclass[i] <- "ceiling_not_computable"
      reason[i] <- "the depth gate passed but no ceiling could be computed"
    } else if ((1 - cl[i]) < tolerance) {
      verdict[i] <- "resolvable"
      rclass[i] <- "deficit_below_tolerance"
      reason[i] <- sprintf("collision deficit %.4f below tolerance %.4f, no margin applied (D57)",
                           1 - cl[i], tolerance)
    } else {
      verdict[i] <- "not_resolvable"
      rclass[i] <- "deficit_at_or_above_tolerance"
      reason[i] <- sprintf("collision deficit %.4f at or above tolerance %.4f, no margin applied (D57)",
                           1 - cl[i], tolerance)
    }
  }

  bad <- setdiff(unique(rclass), abstain_reason_classes())
  if (length(bad)) cli::cli_abort("Internal: unknown reason class {.val {bad}}.")

  out <- res
  out$verdict <- verdict
  out$reason <- reason
  out$reason_class <- rclass
  # D60's denominator, marked rather than recomputed downstream. Taxonomic refusals are excluded
  # because a reference source that holds one taxon makes not_resolvable correct at that
  # resolution: such a row is not capable of being wrong, and counting it would dilute the rate.
  out$in_secondary_denominator <- verdict == "not_resolvable" &
    rclass == "deficit_at_or_above_tolerance"
  out$rule_id <- hit$rule_id[1]
  out$rule_status <- hit$status[1]
  # Carried rather than left to the caller to restate. D21's failure mode is a decision-relevant
  # number that exists in two places and can disagree; the report reads the tolerance that was
  # actually applied instead of being told it a second time.
  out$tolerance <- as.numeric(tolerance)

  if (anyNA(out$verdict)) cli::cli_abort("Internal: a row was left without a verdict.")
  validate_resolvability(out)
  out
}

#' Summarise an abstention result
#'
#' Counts verdicts and reason classes, and reports the two denominators D60 keeps apart.
#'
#' @param x A table from [abstain()].
#' @return A list with `unit = "panel-assay"`.
#' @export
abstain_summary <- function(x) {
  need <- c("verdict", "reason_class", "in_secondary_denominator")
  absent <- setdiff(need, names(x))
  if (length(absent)) cli::cli_abort("{.arg x} is missing column{?s}: {.field {absent}}; is it from {.fn abstain}?")
  nr <- sum(x$verdict == "not_resolvable")
  set_unit(list(
    n_rows = nrow(x),
    verdicts = table(factor(x$verdict, levels = verdicts())),
    reason_classes = table(factor(x$reason_class, levels = abstain_reason_classes())),
    n_not_resolvable = nr,
    n_in_secondary_denominator = sum(x$in_secondary_denominator),
    n_excluded_taxonomic = sum(x$reason_class == "reference_taxon_shared"),
    rule_status = unique(x$rule_status)
  ), "panel-assay")
}
