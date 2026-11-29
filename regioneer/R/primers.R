#' IUPAC nucleotide codes
#'
#' The degenerate base codes and the concrete bases each stands for. Used for expansion, for
#' matching without expansion, and for the IUPAC-aware complement.
#'
#' @return A named list mapping each code to its bases.
#' @export
iupac_codes <- function() {
  list(A = "A", C = "C", G = "G", T = "T",
       R = c("A", "G"), Y = c("C", "T"), S = c("C", "G"), W = c("A", "T"),
       K = c("G", "T"), M = c("A", "C"),
       B = c("C", "G", "T"), D = c("A", "G", "T"), H = c("A", "C", "T"),
       V = c("A", "C", "G"), N = c("A", "C", "G", "T"))
}

#' Degeneracy of an oligo
#'
#' The number of concrete sequences an oligo stands for, which is the product of its codes'
#' sizes. Computed without expanding, so it is safe on a primer that would be too degenerate
#' to expand.
#'
#' @param oligo A primer sequence, 5' to 3', IUPAC allowed.
#' @return A single number.
#' @export
iupac_degeneracy <- function(oligo) {
  b <- check_oligo(oligo)
  prod(vapply(iupac_codes()[b], length, integer(1)))
}

check_oligo <- function(oligo) {
  if (!is.character(oligo) || length(oligo) != 1L || is.na(oligo) || !nzchar(oligo)) {
    cli::cli_abort("An oligo must be a single non-empty string.")
  }
  b <- strsplit(toupper(oligo), "", fixed = TRUE)[[1]]
  bad <- setdiff(unique(b), names(iupac_codes()))
  if (length(bad)) {
    cli::cli_abort(c("Oligo contains {length(bad)} non-IUPAC character{?s}: {.val {bad}}.",
                     "i" = "An unreadable oligo is reported, never silently skipped or cleaned."))
  }
  b
}

#' Expand IUPAC degeneracies
#'
#' Expands an oligo into every concrete sequence it stands for. Stage 2.3 rule 7 requires this
#' to be correct; a highly degenerate primer can stand for more sequences than is useful to
#' enumerate, so `max_expansions` is a hard stop rather than a silent truncation. Use
#' [iupac_matches()] when matching is all that is needed, since it never expands.
#'
#' @param oligo A primer sequence, 5' to 3', IUPAC allowed.
#' @param max_expansions Refuse, rather than truncate, above this many sequences.
#' @return A character vector of concrete sequences, in a deterministic order.
#' @export
iupac_expand <- function(oligo, max_expansions = 1e6) {
  b <- check_oligo(oligo)
  n <- iupac_degeneracy(oligo)
  if (n > max_expansions) {
    cli::cli_abort(c(
      "Oligo expands to {format(n, big.mark = ',', scientific = FALSE)} sequences, above \\
       max_expansions = {format(max_expansions, big.mark = ',', scientific = FALSE)}.",
      "i" = "Nothing is truncated. Raise the limit deliberately, or use {.fn iupac_matches}, \\
             which matches without expanding."))
  }
  parts <- iupac_codes()[b]
  out <- parts[[1]]
  for (i in seq_along(parts)[-1]) {
    out <- paste0(rep(out, each = length(parts[[i]])), rep(parts[[i]], times = length(out)))
  }
  sort(out)
}

#' Does a degenerate oligo match a concrete sequence
#'
#' Matches position by position against the IUPAC code sets, without expanding, so it is safe
#' on any degeneracy. The target must be concrete: a degenerate base in the template is not
#' evidence and is never treated as a wildcard match.
#'
#' @param oligo A primer sequence, 5' to 3', IUPAC allowed. **Read literally, position 1 to
#'   position `length(oligo)`** - see `oligo_reverse_complemented` for what that means when the
#'   caller has reverse-complemented a primer before calling this.
#' @param target A concrete sequence of the same length, A, C, G or T only.
#' @param max_mismatch Number of mismatching positions permitted overall.
#' @param three_prime A [three_prime_policy()], or `NULL` for no terminal rule. Applies to the
#'   **biological** 3' end of the real primer - see `oligo_reverse_complemented`.
#' @param oligo_reverse_complemented Set `TRUE` when `oligo` is itself a reverse complement of
#'   the primer whose 3' end the policy is meant to protect (as [ispcr_one()] passes for the
#'   reverse primer, per Stage 2.3 rule 7). Reverse-complementing a sequence flips which end is
#'   which: the primer's own 3'-most base becomes the FIRST character of its reverse complement,
#'   not the last. A found defect (Q29, 26 November 2026): `three_prime` was applied via
#'   `utils::tail()` unconditionally, so every prior caller checked the reverse primer's
#'   **5'** end under the name of a "3' policy" and never exercised the real 3' end at all -
#'   verified directly with a hand-built probe (a mismatch planted at the reverse primer's true
#'   3' end was NOT caught; one planted at its true 5' end WAS, backwards from the biology the
#'   policy exists to encode). Caught before it affected any reported result: no run anywhere in
#'   this project had ever supplied a non-`NULL` `three_prime`, this parameter being new with
#'   Q29's resolution. Default `FALSE` preserves the exact, now-corrected behaviour for the
#'   forward primer, which is never reverse-complemented before matching.
#' @return `TRUE` or `FALSE`.
#' @export
iupac_matches <- function(oligo, target, max_mismatch = 0L, three_prime = NULL,
                          oligo_reverse_complemented = FALSE) {
  b <- check_oligo(oligo)
  t <- strsplit(toupper(target), "", fixed = TRUE)[[1]]
  if (length(t) != length(b)) return(FALSE)
  if (any(!t %in% c("A", "C", "G", "T"))) {
    cli::cli_abort(c("The target contains a non-concrete base.",
                     "i" = "An ambiguous template base is not evidence and is never matched as a wildcard."))
  }
  codes <- iupac_codes()
  hit <- vapply(seq_along(b), function(i) t[i] %in% codes[[b[i]]], logical(1))
  if (sum(!hit) > max_mismatch) return(FALSE)
  if (!is.null(three_prime)) {
    k <- three_prime$n_terminal
    if (k > length(b)) {
      cli::cli_abort("The terminal 3' window ({k}) is longer than the oligo ({length(b)}).")
    }
    # The real primer's 3'-most k bases are oligo's LAST k positions ordinarily, but its FIRST
    # k positions when `oligo` is itself a reverse complement (reverse-complementing swaps
    # which end is which). Getting this backwards means checking the wrong end silently.
    terminal_hit <- if (oligo_reverse_complemented) utils::head(hit, k) else utils::tail(hit, k)
    tail_mm <- sum(!terminal_hit)
    if (tail_mm > three_prime$max_mismatch) return(FALSE)
  }
  TRUE
}

#' Where a degenerate oligo mismatches a concrete sequence
#'
#' Protocol section 8.2 requires primer mismatches to be recorded **by position**, not only
#' counted. This reports which positions, in the real primer's own 5'-to-3' coordinate -
#' correcting for `oligo_reverse_complemented` the same way [iupac_matches()] does for its
#' terminal window, so a position reported here means the same thing whether the oligo was the
#' forward primer as given or the reverse primer's reverse complement.
#'
#' @param oligo A primer sequence, 5' to 3', IUPAC allowed. May itself be a reverse complement;
#'   see `oligo_reverse_complemented`.
#' @param target A concrete sequence of the same length, A, C, G or T only.
#' @param oligo_reverse_complemented Set `TRUE` when `oligo` is a reverse complement, so
#'   returned positions are given in the real primer's own 5'-to-3' coordinate rather than the
#'   search string's. See [iupac_matches()].
#' @return An integer vector of 1-based mismatch positions in the real primer's own 5'-to-3'
#'   coordinate, sorted ascending, empty if the match is exact.
#' @export
mismatch_positions <- function(oligo, target, oligo_reverse_complemented = FALSE) {
  b <- check_oligo(oligo)
  t <- strsplit(toupper(target), "", fixed = TRUE)[[1]]
  if (length(t) != length(b)) {
    cli::cli_abort("{.arg oligo} and {.arg target} must be the same length.")
  }
  if (any(!t %in% c("A", "C", "G", "T"))) {
    cli::cli_abort(c("The target contains a non-concrete base.",
                     "i" = "An ambiguous template base is not evidence and is never matched as a wildcard."))
  }
  codes <- iupac_codes()
  hit <- vapply(seq_along(b), function(i) t[i] %in% codes[[b[i]]], logical(1))
  pos <- which(!hit)
  if (oligo_reverse_complemented) pos <- length(b) - pos + 1L
  sort(pos)
}

#' IUPAC-aware reverse complement
#'
#' The reverse primer is reverse-complemented for template matching, per Stage 2.3 rule 7.
#' Degenerate codes complement to the code standing for the complemented base set, so the
#' operation is lossless and its own inverse.
#'
#' @param oligo A sequence, IUPAC allowed.
#' @return The reverse complement, as a single string.
#' @export
reverse_complement <- function(oligo) {
  b <- check_oligo(oligo)
  codes <- iupac_codes()
  comp1 <- c(A = "T", C = "G", G = "C", T = "A")
  lookup <- vapply(names(codes), function(k) {
    set <- sort(unname(comp1[codes[[k]]]))
    names(codes)[vapply(codes, function(v) identical(sort(v), set), logical(1))][1]
  }, character(1))
  paste(rev(unname(lookup[b])), collapse = "")
}

#' An explicit terminal 3' policy
#'
#' Stage 2.3 rule 7 requires the 3' policy to be explicit. Both values are **required
#' arguments with no default**: a terminal-window size and a mismatch allowance are thresholds,
#' and a threshold must trace to a numbered decision rather than appear as a function default.
#'
#' @param n_terminal Number of 3'-most bases the rule applies to.
#' @param max_mismatch Mismatches permitted inside that window.
#' @param basis Free text naming the decision or source this policy traces to.
#' @return An object of class `three_prime_policy` with `unit = "oligo position"`.
#' @export
three_prime_policy <- function(n_terminal, max_mismatch, basis) {
  if (missing(n_terminal) || missing(max_mismatch) || missing(basis)) {
    cli::cli_abort(c("{.fn three_prime_policy} requires {.arg n_terminal}, {.arg max_mismatch} and {.arg basis}.",
                     "i" = "These are thresholds. They trace to a numbered decision, not to a default."))
  }
  if (n_terminal < 1L) cli::cli_abort("{.arg n_terminal} must be at least 1.")
  if (max_mismatch < 0L) cli::cli_abort("{.arg max_mismatch} must not be negative.")
  if (!is.character(basis) || !nzchar(basis)) cli::cli_abort("{.arg basis} must state where the values come from.")
  out <- list(n_terminal = as.integer(n_terminal),
              max_mismatch = as.integer(max_mismatch), basis = basis)
  class(out) <- "three_prime_policy"
  set_unit(out, "oligo position")
}

#' @describeIn three_prime_policy Print a 3' policy.
#' @param x A `three_prime_policy`.
#' @param ... Unused.
#' @export
print.three_prime_policy <- function(x, ...) {
  cli::cli_text("{.cls three_prime_policy}  unit: {.val {unit_of(x)}}")
  cli::cli_text("at most {x$max_mismatch} mismatch{?es} in the 3'-most {x$n_terminal} base{?s}")
  cli::cli_text("basis: {x$basis}")
  invisible(x)
}

#' Required primer-table columns
#'
#' Implementation plan Stage 5.1: oligos 5' to 3' with IUPAC degeneracies, the original
#' citation, the intended domain, the expected span and the supported platform.
#'
#' @return A character vector of required column names.
#' @export
primer_columns <- function() {
  c("name", "direction", "sequence", "citation", "intended_domain", "expected_span", "platform")
}

#' Load and validate the primer table
#'
#' Primer names are not unique across variants, so the table is keyed on name **and** sequence
#' and a name reused for a different oligo is reported rather than resolved. Every oligo is
#' checked for IUPAC validity; an unreadable oligo stops the load rather than being dropped.
#'
#' @param path Path to a tab-separated primer table.
#' @return A `data.table` with the columns of [primer_columns()] plus `degeneracy`, carrying
#'   `unit = "oligo"`.
#' @export
primers_load <- function(path = system.file("extdata", "primers.tsv", package = "regioneer")) {
  if (!file.exists(path) || !nzchar(path)) cli::cli_abort("Primer table not found: {.path {path}}.")
  p <- data.table::fread(path, sep = "\t", colClasses = "character", na.strings = NULL)
  missing <- setdiff(primer_columns(), names(p))
  if (length(missing)) cli::cli_abort("Primer table is missing column{?s}: {.field {missing}}.")
  if (!nrow(p)) cli::cli_abort("Primer table has no rows.")
  for (f in primer_columns()) {
    if (any(!nzchar(p[[f]]))) {
      cli::cli_abort(c("Primer table has a blank {.field {f}}.",
                       "i" = "Missing primer metadata is reported, never imputed. An oligo without a citation cannot be verified against its primary record."))
    }
  }
  if (!all(toupper(p$direction) %in% c("F", "R", "FORWARD", "REVERSE"))) {
    cli::cli_abort("{.field direction} must be F/forward or R/reverse.")
  }
  deg <- vapply(p$sequence, function(s) iupac_degeneracy(s), numeric(1), USE.NAMES = FALSE)
  clash <- p[, list(n_seq = data.table::uniqueN(toupper(sequence))), by = "name"][n_seq > 1L]
  if (nrow(clash)) {
    cli::cli_abort(c("{nrow(clash)} primer name{?s} map to more than one sequence: {.val {clash$name}}.",
                     "i" = "Primer names are not unique across variants. Verify each oligo against its primary record; the clash is reported, not resolved here."))
  }
  p[, "degeneracy" := deg]
  set_unit(p[], "oligo")
}
