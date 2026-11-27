#' Construct a panel
#'
#' A `panel` is one target taxon plus its declared or habitat-supplied neighbours. The unit of
#' analysis is the panel.
#'
#' @param target Target taxon.
#' @param neighbours Character vector of neighbour taxa.
#' @param habitat Habitat label, or `NA_character_`.
#' @param neighbour_source One of `"declared"` or `"habitat_suggested"`.
#' @param reference_counts Named integer vector of reference counts, one per member, named by
#'   taxon and including the target.
#' @return An object of class `panel` with `unit = "panel"`.
#' @export
panel <- function(target, neighbours, habitat = NA_character_,
                  neighbour_source = c("declared", "habitat_suggested"),
                  reference_counts = NULL) {
  neighbour_source <- match.arg(neighbour_source)
  if (!is.character(target) || length(target) != 1L) cli::cli_abort("{.arg target} must be one taxon.")
  if (!is.character(neighbours) || !length(neighbours)) cli::cli_abort("{.arg neighbours} must be a non-empty character vector.")
  if (target %in% neighbours) cli::cli_abort("The target must not also appear as a neighbour.")
  out <- list(target = target, neighbours = neighbours, habitat = habitat,
              neighbour_source = neighbour_source, reference_counts = reference_counts)
  class(out) <- "panel"
  set_unit(out, "panel")
}

#' @describeIn panel Validate a panel.
#' @param x A `panel`.
#' @export
validate_panel <- function(x) {
  if (!inherits(x, "panel")) cli::cli_abort("Not a {.cls panel}.")
  if (!identical(unit_of(x), "panel")) cli::cli_abort("Missing or wrong {.field unit} attribute.")
  if (!is.null(x$reference_counts)) {
    members <- c(x$target, x$neighbours)
    missing <- setdiff(members, names(x$reference_counts))
    if (length(missing)) cli::cli_abort("{.field reference_counts} is missing member{?s}: {.val {missing}}.")
  }
  invisible(x)
}

#' @describeIn panel Print a panel.
#' @param ... Unused.
#' @export
print.panel <- function(x, ...) {
  cli::cli_text("{.cls panel}  unit: {.val {unit_of(x)}}")
  cli::cli_text("target: {.val {x$target}}   neighbours: {length(x$neighbours)}   \\
                 source: {.val {x$neighbour_source}}   habitat: {.val {x$habitat}}")
  invisible(x)
}

#' Columns of a panel definition file
#'
#' **Long form: one row per panel member, with a role.** Not one row per panel with the
#' neighbours in a delimited column. A delimited column cannot be validated per member, cannot
#' carry a per-member reference count, and hides a duplicated member inside a string. The same
#' normalisation argument applies here as to the primer tables.
#'
#' @return A character vector of required column names.
#' @export
panel_columns <- function() {
  c("panel_id", "species", "role", "habitat", "neighbour_source")
}

#' @rdname panel_columns
#' @return `panel_roles()` returns the permitted values of `role`.
#' @export
panel_roles <- function() c("target", "neighbour")

#' Validate a panel definition file
#'
#' The gate a panel passes before it can be resolved. It runs before an end-to-end pass rather
#' than during one, so a malformed panel is a refusal at the start instead of a confusing
#' failure in the middle.
#'
#' **It reports every problem it finds, not the first.** A validator that stops at the first
#' fault makes the caller iterate once per fault, and a panel file with four faults then looks
#' like four separate problems rather than one bad file.
#'
#' @section Reconciliation against the reference store:
#'
#' With `store` given, every panel member is looked up in it and a member with no reference
#' sequence is reported. This is also how D65's cases surface: `Micrococcus aloeverae` and
#' `Micrococcus luteus` are one taxon in the declared reference source, so a store built from
#' that source carries only one of the two names and the other is reported as having no
#' reference. The validator does not merge them - that is D65's decision and it belongs to
#' [abstain()], which refuses with a reason. Here the fact is simply surfaced.
#'
#' Without `store`, structure is checked and reconciliation is skipped. The returned panels then
#' carry no `reference_counts`, which is an honest absence rather than a count of zero (D66).
#'
#' @param panels Path to a tab-separated panel definition file, or a `data.frame` of
#'   [panel_columns()].
#' @param store Optional [reference_store()] to reconcile members against.
#' @return A named list of [panel] objects, one per `panel_id`, `unit = "panel"`.
#' @seealso [panel()], [panel_columns()]
#' @export
panels_validate <- function(panels, store = NULL) {
  p <- panels_read(panels)
  issues <- character(0)
  add <- function(...) issues <<- c(issues, paste0(...))

  for (f in panel_columns()) {
    blank <- which(!nzchar(trimws(as.character(p[[f]]))))
    if (length(blank)) {
      add("blank ", f, " on row", if (length(blank) > 1L) "s " else " ",
          paste(blank, collapse = ", "),
          "; a panel member without its ", f, " cannot be audited")
    }
  }
  bad_role <- setdiff(unique(p$role), panel_roles())
  if (length(bad_role)) {
    add("role must be one of ", paste(panel_roles(), collapse = " or "), ", not ",
        paste(sprintf("'%s'", bad_role), collapse = ", "))
  }

  ids <- unique(p$panel_id)
  for (id in ids) {
    i <- p$panel_id == id
    sub <- p[i, , drop = FALSE]
    tg <- sub$species[sub$role == "target"]
    nb <- sub$species[sub$role == "neighbour"]
    if (length(tg) != 1L) {
      add("panel '", id, "' has ", length(tg), " target rows; exactly one is required")
    }
    if (!length(nb)) {
      add("panel '", id, "' has no neighbour; a panel with no congener poses no question")
    }
    dup <- unique(sub$species[duplicated(sub$species)])
    if (length(dup)) {
      add("panel '", id, "' lists ", paste(sprintf("'%s'", dup), collapse = ", "),
          " more than once; a member cannot be its own confuser")
    }
    for (f in c("habitat", "neighbour_source")) {
      u <- unique(as.character(sub[[f]]))
      if (length(u) > 1L) {
        add("panel '", id, "' carries ", length(u), " values for ", f, ": ",
            paste(sprintf("'%s'", u), collapse = ", "), "; one panel has one ", f)
      }
    }
    bs <- setdiff(unique(as.character(sub$neighbour_source)), c("declared", "habitat_suggested"))
    if (length(bs)) {
      add("panel '", id, "' has neighbour_source ",
          paste(sprintf("'%s'", bs), collapse = ", "),
          "; permitted: declared, habitat_suggested")
    }
  }

  counts <- NULL
  if (!is.null(store)) {
    validate_reference_store(store)
    d <- as.data.frame(store)
    counts <- table(d$species)
    for (id in ids) {
      sub <- p[p$panel_id == id, , drop = FALSE]
      absent <- setdiff(unique(sub$species), names(counts))
      if (length(absent)) {
        add("panel '", id, "' has member", if (length(absent) > 1L) "s " else " ",
            paste(sprintf("'%s'", absent), collapse = ", "),
            " with no reference sequence in the store")
      }
    }
  }

  if (length(issues)) {
    cli::cli_abort(c(
      "{length(issues)} problem{?s} in the panel definition{?s}:",
      stats::setNames(issues, rep("x", length(issues))),
      "i" = "Every problem found is listed; the file is not read again one fault at a time."
    ))
  }

  out <- lapply(ids, function(id) {
    sub <- p[p$panel_id == id, , drop = FALSE]
    members <- unique(sub$species)
    rc <- NULL
    if (!is.null(counts)) {
      rc <- as.integer(counts[members])
      names(rc) <- members
    }
    panel(sub$species[sub$role == "target"][1],
          sub$species[sub$role == "neighbour"],
          habitat = as.character(sub$habitat[1]),
          neighbour_source = as.character(sub$neighbour_source[1]),
          reference_counts = rc)
  })
  names(out) <- ids
  set_unit(out, "panel")
}

#' @rdname panels_validate
#' @export
panels_read <- function(panels) {
  if (is.data.frame(panels)) {
    p <- as.data.frame(panels, stringsAsFactors = FALSE)
  } else {
    if (!is.character(panels) || length(panels) != 1L) {
      cli::cli_abort("{.arg panels} must be one file path or a {.cls data.frame}.")
    }
    if (!file.exists(panels)) cli::cli_abort("Panel file not found: {.path {panels}}.")
    p <- as.data.frame(data.table::fread(panels, sep = "\t", na.strings = NULL,
                                         colClasses = "character"))
    # A row with a missing trailing field makes the reader stop early and return part of the
    # file with only a warning. A panel file that silently loses members is the worst failure
    # this function can have, so the line count is checked against the row count.
    n_lines <- sum(nzchar(trimws(readLines(panels, warn = FALSE))))
    if (nrow(p) != n_lines - 1L) {
      cli::cli_abort(c(
        "Read {nrow(p)} member row{?s} from a file with {n_lines - 1L} data line{?s}.",
        "i" = "A row is ragged: every row needs all {length(panel_columns())} fields."))
    }
  }
  absent <- setdiff(panel_columns(), names(p))
  if (length(absent)) {
    cli::cli_abort(c("Panel definition is missing column{?s}: {.field {absent}}.",
                     "i" = "The form is one row per panel member with a role, not one row per panel."))
  }
  if (!nrow(p)) cli::cli_abort("Panel definition has no rows.")
  for (f in panel_columns()) p[[f]] <- as.character(p[[f]])
  p[, panel_columns(), drop = FALSE]
}

# panels_suggest() moved to habitats.R when A4 implemented it on 23 November 2026.
