#' Attach and read the unit of analysis
#'
#' Every object this package returns carries a `unit` attribute naming the unit of analysis it
#' is counted in. This enforces standing check D11 in code rather than by discipline: three of
#' this project's binding errors were unit-of-analysis mismatches.
#'
#' @param x An object.
#' @param unit A single string naming the unit of analysis.
#' @return `set_unit()` returns `x` with the attribute attached. `unit_of()` returns the
#'   attribute, or `NA_character_` when absent.
#' @export
set_unit <- function(x, unit) {
  if (!is.character(unit) || length(unit) != 1L || is.na(unit) || !nzchar(unit)) {
    cli::cli_abort("{.arg unit} must be a single non-empty string naming the unit of analysis.")
  }
  attr(x, "unit") <- unit
  x
}

#' @rdname set_unit
#' @export
unit_of <- function(x) {
  u <- attr(x, "unit", exact = TRUE)
  if (is.null(u)) NA_character_ else u
}

#' Stop with the activity that will implement this function
#'
#' Used by every engine function in the A2.1 skeleton. The activity ID is carried in the
#' message so a caller is told which activity is outstanding rather than receiving a bare
#' error.
#'
#' @param activity Activity ID, for example `"A2.4"`.
#' @param what Short description of what the function will do.
#' @return Never returns; always raises an error.
#' @export
not_implemented <- function(activity, what) {
  cli::cli_abort(c(
    "not implemented",
    "i" = "{what}",
    "i" = "Scheduled for activity {.strong {activity}}. See REGIONEER_ACTIVITY_PLAN.md."
  ), call = NULL)
}
