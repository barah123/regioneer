#' Columns of a resolvability table
#'
#' @return A character vector of required column names.
#' @export
resolvability_columns <- function() {
  c("panel", "assay", "ceiling", "lower", "min_depth", "mean_depth", "verdict")
}

#' Construct a resolvability table
#'
#' One row is one (panel, assay) pair. A1.2 established that resolvability is fixed per
#' (panel, assay), so that pair is the unit of analysis. Every row records `min_depth`, per
#' implementation plan Stage 2.3 rule 8.
#'
#' @param tbl A `data.frame` with columns `panel`, `assay`, `ceiling`, `lower`, `min_depth`,
#'   `mean_depth`, `verdict`.
#' @return An object of class `resolvability` with `unit = "panel-assay"`.
#' @export
resolvability <- function(tbl) {
  cols <- resolvability_columns()
  if (!is.data.frame(tbl)) cli::cli_abort("{.arg tbl} must be a data.frame or data.table.")
  missing <- setdiff(cols, names(tbl))
  if (length(missing)) cli::cli_abort("{.arg tbl} is missing column{?s}: {.field {missing}}.")
  out <- data.table::as.data.table(tbl)[, cols, with = FALSE]
  data.table::setattr(out, "class", c("resolvability", class(out)))
  set_unit(out, "panel-assay")
}

#' Permitted verdicts
#'
#' The verdict set frozen by D8: a tie-set plus an abstention flag, never a rank.
#'
#' `NA` is permitted and means **no verdict has been assigned yet**, which is the state
#' [resolve()] returns. Assigning a verdict requires the frozen abstention rule, and D29 defers
#' that freeze to the end of Stage 6. An unassigned verdict is therefore an honest state, and
#' distinguishing it from `insufficient_evidence` matters: the first says the rule has not run,
#' the second says the rule ran and refused.
#'
#' @return A character vector of the permitted verdicts, excluding `NA`.
#' @export
verdicts <- function() c("resolvable", "not_resolvable", "insufficient_evidence")

#' @describeIn resolvability Validate a resolvability table.
#' @param x A `resolvability`.
#' @export
validate_resolvability <- function(x) {
  if (!inherits(x, "resolvability")) cli::cli_abort("Not a {.cls resolvability}.")
  if (!identical(unit_of(x), "panel-assay")) cli::cli_abort("Missing or wrong {.field unit} attribute.")
  bad <- setdiff(stats::na.omit(unique(x$verdict)), verdicts())
  if (length(bad)) cli::cli_abort("Unknown verdict{?s}: {.val {bad}}.")
  if (anyNA(x$min_depth)) cli::cli_abort("{.field min_depth} is required on every row (Stage 2.3 rule 8).")
  invisible(x)
}

#' @describeIn resolvability Print a resolvability table.
#' @param ... Unused.
#' @export
print.resolvability <- function(x, ...) {
  cli::cli_text("{.cls resolvability}  unit: {.val {unit_of(x)}}")
  tv <- table(x$verdict, useNA = "no")
  n_na <- sum(is.na(x$verdict))
  parts <- character(0)
  if (length(tv)) parts <- paste(names(tv), unname(tv), sep = "=")
  if (n_na) parts <- c(parts, paste0("not yet assigned=", n_na))
  cli::cli_text("{nrow(x)} panel-assay row{?s}  verdicts: {paste(parts, collapse = '  ')}")
  if (n_na == nrow(x)) {
    cli::cli_text("{.emph No verdict has been assigned: that needs the frozen abstention rule (D29).}")
  }
  if ("ceiling" %in% names(x)) {
    fin <- x$ceiling[is.finite(x$ceiling)]
    if (length(fin)) {
      cli::cli_text("ceiling {sprintf('%.4f', min(fin))} to {sprintf('%.4f', max(fin))}  \\
                     min_depth {min(x$min_depth)}")
    }
  }
  invisible(x)
}
