#' Columns of the refusal rule table
#'
#' The refusal rule is shipped as data, not as branching code. A table in `inst/extdata` can be
#' hashed, diffed and read by a reviewer who does not read R; the same rule expressed as `if`
#' statements across several functions cannot be verified as unchanged, and a freeze that
#' cannot be verified is not a freeze.
#'
#' The rule carries five parameters — tier, habitat, analysis unit, congener-version scope and
#' keying statistic — and two depth fields (D49). One row fixes all seven for one combination.
#'
#' @return A character vector of required column names.
#' @export
refusal_rule_columns <- function() {
  c("rule_id", "analysis_tier", "habitat", "analysis_unit", "congener_scope", "keying_statistic",
    "target_min_depth", "neighbour_min_depth", "verdict_if_below", "applicable", "status",
    "source", "note")
}

#' Path to the shipped refusal rule table
#'
#' @param which `"rule"` for the table itself, `"meta"` for its metadata.
#' @return A file path.
#' @export
refusal_rule_path <- function(which = c("rule", "meta")) {
  which <- match.arg(which)
  f <- if (which == "rule") "refusal_rule.tsv" else "refusal_rule_meta.tsv"
  p <- system.file("extdata", f, package = "regioneer")
  if (!nzchar(p)) cli::cli_abort("Shipped file {.file {f}} not found in the installed package.")
  p
}

#' Load the refusal rule
#'
#' Reads the shipped table and checks its shape. It does **not** check that the rule is frozen;
#' [refusal_rule_frozen()] answers that separately, because a caller may legitimately want to
#' read an unfrozen rule during development and must never do so by accident during evaluation.
#'
#' @param path Path to the table. Defaults to the shipped copy.
#' @return A `data.table`, one row per tier x habitat combination, with
#'   `unit = "tier-habitat"`.
#' @export
refusal_rule <- function(path = refusal_rule_path("rule")) {
  if (!file.exists(path)) cli::cli_abort("Refusal rule table not found: {.path {path}}.")
  r <- data.table::fread(path, sep = "\t", na.strings = NULL, colClasses = "character")
  missing <- setdiff(refusal_rule_columns(), names(r))
  if (length(missing)) {
    cli::cli_abort("Refusal rule table is missing column{?s}: {.field {missing}}.")
  }
  if (!nrow(r)) cli::cli_abort("Refusal rule table has no rows.")
  # A row with a missing trailing field makes the reader stop early and return part of the
  # table with only a warning. A rule table that silently loses rules is the worst failure this
  # file can have, so the line count is checked against the row count.
  n_lines <- sum(nzchar(trimws(readLines(path, warn = FALSE))))
  if (nrow(r) != n_lines - 1L) {
    cli::cli_abort(c(
      "Read {nrow(r)} rule{?s} from a file with {n_lines - 1L} data line{?s}.",
      "i" = "A row is ragged: every row needs all {length(refusal_rule_columns())} fields, including an empty trailing one."
    ))
  }
  if (anyDuplicated(r$rule_id)) {
    cli::cli_abort("Refusal rule table has duplicate {.field rule_id} values.")
  }
  key <- paste(r$analysis_tier, r$habitat, sep = "\r")
  if (anyDuplicated(key)) {
    cli::cli_abort(c("Refusal rule table has two rows for one analysis_tier and habitat.",
                     "i" = "One row must fix the rule for one combination, or lookup is ambiguous."))
  }
  for (f in c("target_min_depth", "neighbour_min_depth")) {
    v <- suppressWarnings(as.integer(r[[f]]))
    if (anyNA(v) || any(v < 1L)) {
      cli::cli_abort("{.field {f}} must be a positive whole number on every row.")
    }
    data.table::set(r, j = f, value = v)
  }
  bad <- setdiff(unique(r$applicable), c("yes", "no"))
  if (length(bad)) cli::cli_abort("{.field applicable} must be yes or no, not {.val {bad}}.")
  for (f in c("rule_id", "analysis_tier", "habitat", "analysis_unit", "congener_scope",
              "keying_statistic", "verdict_if_below", "status", "source")) {
    if (any(!nzchar(r[[f]]))) {
      cli::cli_abort(c("Refusal rule table has a blank {.field {f}}.",
                       "i" = "Every field is part of the rule; a blank one cannot be frozen."))
    }
  }
  set_unit(r[], "tier-habitat")
}

#' Metadata for the refusal rule
#'
#' @param path Path to the metadata file. Defaults to the shipped copy.
#' @return A named character vector, `unit = "rule-table"`.
#' @export
refusal_rule_meta <- function(path = refusal_rule_path("meta")) {
  if (!file.exists(path)) cli::cli_abort("Refusal rule metadata not found: {.path {path}}.")
  m <- data.table::fread(path, sep = "\t", na.strings = NULL, colClasses = "character")
  if (!identical(names(m), c("field", "value"))) {
    cli::cli_abort("Refusal rule metadata must have exactly the columns {.field field} and {.field value}.")
  }
  v <- stats::setNames(m$value, m$field)
  if (anyDuplicated(names(v))) {
    cli::cli_abort("Refusal rule metadata has a repeated {.field field}; the value is ambiguous.")
  }
  need <- c("table_version", "freeze_date", "freeze_stage", "digest", "digest_algorithm")
  absent <- need[!need %in% names(v)]
  if (length(absent)) {
    cli::cli_abort("Refusal rule metadata is missing field{?s}: {.field {absent}}.")
  }
  blank <- need[is.na(v[need]) | !nzchar(v[need])]
  if (length(blank)) {
    cli::cli_abort("Refusal rule metadata leaves field{?s} blank: {.field {blank}}.")
  }
  set_unit(v, "rule-table")
}

#' Checksum of the refusal rule table
#'
#' The digest is taken over the whole file, so any edit at all changes it — a changed note or a
#' reordered row as much as a changed depth. That is deliberate: the freeze is on the file, not
#' on the subset of it that someone judges to be substantive.
#'
#' The algorithm is md5, from base R's `tools` package. It is not a cryptographic guarantee; it
#' detects change, which is what a freeze needs here. A stronger digest would mean adding
#' `openssl` or `digest` to `Imports`, and a new dependency needs an `OPEN_QUESTIONS.md` entry
#' resolved by the project lead first. That entry is open. [refusal_rule_algorithm()] names
#' whatever is in use, so the metadata never labels an md5 as something it is not.
#'
#' @param path Path to the table. Defaults to the shipped copy.
#' @return A single lower-case hexadecimal string, `unit = "file"`.
#' @export
refusal_rule_checksum <- function(path = refusal_rule_path("rule")) {
  if (!file.exists(path)) cli::cli_abort("Refusal rule table not found: {.path {path}}.")
  d <- unname(tools::md5sum(path))
  if (is.na(d)) cli::cli_abort("Could not read {.path {path}} to take its checksum.")
  set_unit(d, "file")
}

#' @rdname refusal_rule_checksum
#' @return `refusal_rule_algorithm()` returns the digest algorithm's name.
#' @export
refusal_rule_algorithm <- function() "md5"

#' Is the refusal rule frozen?
#'
#' A rule is frozen when its metadata carries a freeze date that is not `OPEN`, records the
#' algorithm actually in use, **and** carries a digest matching the table's current one. All
#' three are required: a date without a matching digest records an intention, not a freeze.
#'
#' The rule is deliberately **not** frozen yet. D29 sets the freeze at the exit of Stage 6, and
#' the depth fields are still a fixed-value form that D49 records as the wrong form. Freezing a
#' rule this week that the unseen-mass work is expected to change would supersede it in a
#' month, which is the thing a freeze exists to prevent.
#'
#' @param rule_path,meta_path Paths to the table and its metadata.
#' @return A list with `frozen`, `freeze_date`, `algorithm`, `recorded`, `actual` and `reason`;
#'   `unit = "rule-table"`.
#' @export
refusal_rule_frozen <- function(rule_path = refusal_rule_path("rule"),
                                meta_path = refusal_rule_path("meta")) {
  m <- refusal_rule_meta(meta_path)
  actual <- as.character(refusal_rule_checksum(rule_path))
  recorded <- unname(m[["digest"]])
  alg <- unname(m[["digest_algorithm"]])
  fd <- unname(m[["freeze_date"]])
  reason <- if (identical(fd, "OPEN")) {
    "freeze_date is OPEN; the rule is still under development"
  } else if (identical(recorded, "PENDING")) {
    "freeze_date is set but no digest has been recorded"
  } else if (!identical(alg, refusal_rule_algorithm())) {
    paste0("the recorded digest is ", alg, " but this package computes ",
           refusal_rule_algorithm(), ", so the two cannot be compared")
  } else if (!identical(recorded, actual)) {
    "the table has changed since the recorded digest was taken"
  } else {
    NA_character_
  }
  set_unit(list(frozen = is.na(reason), freeze_date = fd, algorithm = alg,
                recorded = recorded, actual = actual, reason = reason), "rule-table")
}

#' Look up the rule for one tier and habitat
#'
#' @param tier Reference tier, `"deposits_16s"` or `"complete_genomes"`.
#' @param habitat Habitat label, as used in `habitat_panels/`.
#' @param rule A table from [refusal_rule()]. Read from the shipped copy by default.
#' @return A one-row `data.table`, `unit = "tier-habitat"`.
#' @export
refusal_rule_for <- function(tier, habitat, rule = refusal_rule()) {
  if (length(tier) != 1L || length(habitat) != 1L) {
    cli::cli_abort("{.arg tier} and {.arg habitat} must each be a single value.")
  }
  # The match is computed outside `[`. Inside a data.table's `i`, a bare `tier` resolves to the
  # COLUMN named tier, not to this argument, so `rule$tier == tier` would be every row equal to
  # itself and every lookup would succeed with all ten rules.
  idx <- which(rule$analysis_tier == tier & rule$habitat == habitat)
  hit <- rule[idx, , drop = FALSE]
  if (!length(idx)) {
    cli::cli_abort(c(
      "No refusal rule for tier {.val {tier}} in habitat {.val {habitat}}.",
      "i" = "The table has no row for this combination, which is not the same as a rule that refuses.",
      "i" = "Tiers present: {.val {unique(rule$analysis_tier)}}. Habitats present: {.val {unique(rule$habitat)}}."
    ))
  }
  set_unit(hit, "tier-habitat")
}
