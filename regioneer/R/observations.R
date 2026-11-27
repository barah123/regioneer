#' Columns of an observation table
#'
#' @return A character vector of required column names.
#' @export
observation_columns <- function() {
  c("genome", "copy_id", "assay", "insert", "failure_code")
}

#' Construct an observation table
#'
#' One row is one (genome, copy, assay) triple, carrying either the observed insert or a
#' failure code. Failure codes are values, never `NA` and never dropped: implementation plan
#' Stage 2.3 rule 1. A missing amplicon is not an empty sequence, and dropping it inflates
#' performance.
#'
#' @param obs A `data.frame` with columns `genome`, `copy_id`, `assay`, `insert`,
#'   `failure_code`.
#' @return An object of class `observation` with `unit = "genome-copy-assay"`.
#' @export
observation <- function(obs) {
  cols <- observation_columns()
  if (!is.data.frame(obs)) cli::cli_abort("{.arg obs} must be a data.frame or data.table.")
  missing <- setdiff(cols, names(obs))
  if (length(missing)) cli::cli_abort("{.arg obs} is missing column{?s}: {.field {missing}}.")
  out <- data.table::as.data.table(obs)[, cols, with = FALSE]
  data.table::setattr(out, "class", c("observation", class(out)))
  set_unit(out, "genome-copy-assay")
}

#' Permitted failure codes
#'
#' The four codes of implementation plan Stage 2.3 rule 1. A row carries exactly one of a
#' non-empty insert or one of these codes.
#'
#' @return A character vector of the permitted failure codes.
#' @export
failure_codes <- function() {
  c("no_product", "multiple_products", "ambiguous_length", "insert_not_covered")
}

#' @describeIn observation Validate an observation table.
#' @param x An `observation`.
#' @export
validate_observation <- function(x) {
  if (!inherits(x, "observation")) cli::cli_abort("Not an {.cls observation}.")
  if (!identical(unit_of(x), "genome-copy-assay")) cli::cli_abort("Missing or wrong {.field unit} attribute.")
  has_insert <- !is.na(x$insert) & nzchar(x$insert)
  has_code <- !is.na(x$failure_code)
  if (any(has_insert & has_code)) cli::cli_abort("A row carries both an insert and a failure code.")
  if (any(!has_insert & !has_code)) {
    cli::cli_abort("A row carries neither an insert nor a failure code. A failure is a value, never {.code NA}.")
  }
  bad <- setdiff(stats::na.omit(unique(x$failure_code)), failure_codes())
  if (length(bad)) cli::cli_abort("Unknown failure code{?s}: {.val {bad}}.")
  invisible(x)
}

#' @describeIn observation Print an observation table.
#' @param ... Unused.
#' @export
print.observation <- function(x, ...) {
  cli::cli_text("{.cls observation}  unit: {.val {unit_of(x)}}")
  n_fail <- sum(!is.na(x$failure_code))
  cli::cli_text("{nrow(x)} rows  {nrow(x) - n_fail} with an insert  {n_fail} failure{?s}")
  invisible(x)
}
