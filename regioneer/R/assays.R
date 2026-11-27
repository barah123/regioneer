#' Construct an assay
#'
#' An `assay` is a primer pair plus the strand policy, trim rule and read layout that turn it
#' into something a laboratory can run. Implementation plan section 5 is explicit that a region
#' is not an assay. The unit of analysis is the assay.
#'
#' @param name Assay name.
#' @param forward,reverse Primer sequences, 5' to 3', IUPAC allowed.
#' @param strand_policy Strand search policy.
#' @param trim_rule Trim rule applied before any scoring.
#' @param read_layout One of `"SE"` or `"PE"`.
#' @param read_length Read length in nucleotides.
#' @param min_merge_overlap Minimum overlap required to merge a pair, in nucleotides.
#' @param downstream Downstream processing label.
#' @return An object of class `assay` with `unit = "assay"`.
#' @export
assay <- function(name, forward, reverse, strand_policy = "both",
                  trim_rule = "remove_primer_derived_bases",
                  read_layout = c("PE", "SE"), read_length = 250L,
                  min_merge_overlap = 20L, downstream = NA_character_) {
  read_layout <- match.arg(read_layout)
  for (nm in c("name", "forward", "reverse")) {
    v <- get(nm)
    if (!is.character(v) || length(v) != 1L || !nzchar(v)) cli::cli_abort("{.arg {nm}} must be a single non-empty string.")
  }
  out <- list(name = name, forward = forward, reverse = reverse,
              strand_policy = strand_policy, trim_rule = trim_rule,
              read_layout = read_layout, read_length = as.integer(read_length),
              min_merge_overlap = as.integer(min_merge_overlap), downstream = downstream)
  class(out) <- "assay"
  set_unit(out, "assay")
}

#' @describeIn assay Validate an assay.
#' @param x An `assay`.
#' @export
validate_assay <- function(x) {
  if (!inherits(x, "assay")) cli::cli_abort("Not an {.cls assay}.")
  if (!identical(unit_of(x), "assay")) cli::cli_abort("Missing or wrong {.field unit} attribute.")
  iupac <- "^[ACGTRYSWKMBDHVN]+$"
  if (!grepl(iupac, toupper(x$forward)) || !grepl(iupac, toupper(x$reverse))) {
    cli::cli_abort("Primers must contain only IUPAC nucleotide codes.")
  }
  if (x$read_layout == "SE" && x$min_merge_overlap > 0L) {
    cli::cli_abort("A single-end layout cannot require a merge overlap.")
  }
  invisible(x)
}

#' @describeIn assay Print an assay.
#' @param ... Unused.
#' @export
print.assay <- function(x, ...) {
  cli::cli_text("{.cls assay}  unit: {.val {unit_of(x)}}")
  cli::cli_text("{.val {x$name}}  {x$read_layout} {x$read_length}nt  \\
                 overlap >= {x$min_merge_overlap}  strand: {x$strand_policy}")
  invisible(x)
}

# assays_extract() moved to ispcr.R when A2.4 implemented it on 23 November 2026.
