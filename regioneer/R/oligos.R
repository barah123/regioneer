#' Columns of the oligo table
#'
#' D68. One row per primer. Separate from [assay_table_columns()], which names the pair.
#'
#' **Why two tables.** A single wide table (`name, forward, reverse`) duplicates a sequence
#' wherever an oligo is reused, so a typo in one copy diverges from the others silently. A single
#' long table (`name, direction, sequence`) cannot express which forward oligo belongs to which
#' reverse, which is why pairing had to go through `expected_span` and why a span carrying two
#' forward oligos could only be reported as an ambiguity. Naming both oligos on the assay row
#' makes pairing a **reference rather than an inference**, and two forward variants for one span
#' become two ordinary assay rows.
#'
#' `variant` and `citation` are not decoration. 515F and 806R both have widely-used modified
#' forms that differ from the originals, and the modified versions are what much of the field
#' now runs. A table citing "515F" without saying which variant is ambiguous in a way that
#' changes taxon coverage, so the variant and its originating paper are required per oligo.
#'
#' @return A character vector of required column names.
#' @export
oligo_columns <- function() {
  c("oligo_id", "common_name", "variant", "direction", "sequence", "degeneracy",
    "citation_doi", "citation_short", "verified_from", "verified_date", "note")
}

#' `pairing_provenance` is one of `"documented-by-source"` (the forward and reverse oligos are
#' named as a pair in one retrieved record) or `"declared-by-this-project"` (no retrieved record
#' states this pairing; this project assembled it from two independently-verified oligos). Q31:
#' two forward oligos, or two reverse oligos, for one span are two ordinary rows (D68); two
#' *pairings* of the same oligos are the same case one level up, and the column records which
#' kind each row is rather than letting either look like the other.
#'
#' @return `assay_table_columns()` returns the columns of the assay table: one row per assay,
#'   naming its two oligos by `oligo_id`.
#' @rdname oligo_columns
#' @export
assay_table_columns <- function() {
  c("assay_id", "expected_span", "forward_oligo_id", "reverse_oligo_id", "read_layout",
    "read_length", "min_merge_overlap", "intended_domain", "platform", "pairing_provenance",
    "note")
}

#' Load the oligo table
#'
#' @param path Path to a tab-separated oligo table. Defaults to the shipped copy.
#' @return A `data.table` with the columns of [oligo_columns()], `unit = "oligo"`.
#' @export
oligos_load <- function(path = system.file("extdata", "oligos.tsv", package = "regioneer")) {
  t <- primer_table_read(path, oligo_columns(), "oligo")
  if (!nrow(t)) return(set_unit(t, "oligo"))
  if (anyDuplicated(t$oligo_id)) {
    cli::cli_abort("Duplicate {.field oligo_id}: {.val {unique(t$oligo_id[duplicated(t$oligo_id)])}}.")
  }
  if (!all(toupper(substr(t$direction, 1L, 1L)) %in% c("F", "R"))) {
    cli::cli_abort("{.field direction} must be forward or reverse on every row.")
  }
  for (f in c("sequence", "citation_doi", "variant", "verified_from", "verified_date")) {
    if (any(!nzchar(t[[f]]))) {
      cli::cli_abort(c("Blank {.field {f}} in the oligo table.",
                       "i" = "An oligo without its variant and its primary record cannot be verified; D68 and D21 both require it."))
    }
  }
  # the stored degeneracy must agree with the sequence, or one of the two is wrong
  deg <- vapply(t$sequence, iupac_degeneracy, numeric(1), USE.NAMES = FALSE)
  stated <- suppressWarnings(as.numeric(t$degeneracy))
  bad <- which(is.na(stated) | stated != deg)
  if (length(bad)) {
    cli::cli_abort(c(
      "{length(bad)} oligo{?s} state a {.field degeneracy} that disagrees with the sequence: {.val {t$oligo_id[bad]}}.",
      "i" = "Computed {.val {deg[bad]}}, stated {.val {t$degeneracy[bad]}}."))
  }
  set_unit(t, "oligo")
}

#' Load the assay table
#'
#' @param path Path to a tab-separated assay table. Defaults to the shipped copy.
#' @param oligos An oligo table from [oligos_load()], used to resolve the two references.
#' @return A `data.table` with the columns of [assay_table_columns()], `unit = "assay"`.
#' @export
assay_table_load <- function(path = system.file("extdata", "assays.tsv", package = "regioneer"),
                             oligos = NULL) {
  t <- primer_table_read(path, assay_table_columns(), "assay")
  if (!nrow(t)) return(set_unit(t, "assay"))
  if (anyDuplicated(t$assay_id)) {
    cli::cli_abort("Duplicate {.field assay_id}: {.val {unique(t$assay_id[duplicated(t$assay_id)])}}.")
  }
  if (!is.null(oligos)) {
    for (f in c("forward_oligo_id", "reverse_oligo_id")) {
      absent <- setdiff(t[[f]], oligos$oligo_id)
      if (length(absent)) {
        cli::cli_abort(c("{.field {f}} names {length(absent)} oligo{?s} the oligo table does not define: {.val {absent}}.",
                         "i" = "Pairing is a reference, so a dangling reference is an error rather than an inference."))
      }
    }
    dirs <- stats::setNames(toupper(substr(oligos$direction, 1L, 1L)), oligos$oligo_id)
    wrongf <- t$assay_id[dirs[t$forward_oligo_id] != "F"]
    wrongr <- t$assay_id[dirs[t$reverse_oligo_id] != "R"]
    if (length(wrongf) || length(wrongr)) {
      cli::cli_abort(c("An assay names an oligo in the wrong direction.",
                       "x" = if (length(wrongf)) "forward slot is not a forward oligo: {.val {wrongf}}" else NULL,
                       "x" = if (length(wrongr)) "reverse slot is not a reverse oligo: {.val {wrongr}}" else NULL))
    }
  }
  set_unit(t, "assay")
}

#' Build [assay()] objects from the two tables
#'
#' Replaces the `expected_span` grouping the single long table forced. Under D68 two forward
#' variants for one span are two assay rows, so there is nothing left to refuse.
#'
#' @param oligos An oligo table from [oligos_load()].
#' @param assays An assay table from [assay_table_load()].
#' @return A list of [assay] objects.
#' @export
assays_from_tables <- function(oligos = oligos_load(), assays = assay_table_load()) {
  if (!nrow(assays)) cli::cli_abort("The assay table defines no assays.")
  assay_table_load_check(oligos, assays)
  seqs <- stats::setNames(oligos$sequence, oligos$oligo_id)
  lapply(seq_len(nrow(assays)), function(i) {
    r <- assays[i, ]
    assay(r$assay_id, seqs[[r$forward_oligo_id]], seqs[[r$reverse_oligo_id]],
          read_layout = r$read_layout,
          read_length = as.integer(r$read_length),
          min_merge_overlap = as.integer(r$min_merge_overlap))
  })
}

assay_table_load_check <- function(oligos, assays) {
  absent <- setdiff(c(assays$forward_oligo_id, assays$reverse_oligo_id), oligos$oligo_id)
  if (length(absent)) {
    cli::cli_abort("The assay table references undefined oligo{?s}: {.val {absent}}.")
  }
  invisible(TRUE)
}

# Shared reader. The ragged-row guard is the same one the refusal rule and the panel definition
# use: fread discards a short row with only a warning, and a primer table that silently loses a
# row would put an unverified oligo into an assay.
primer_table_read <- function(path, cols, what) {
  if (!is.character(path) || length(path) != 1L || !nzchar(path)) {
    cli::cli_abort("{.arg path} must be one file path.")
  }
  if (!file.exists(path)) cli::cli_abort("{what} table not found: {.path {path}}.")
  t <- data.table::fread(path, sep = "\t", na.strings = NULL, colClasses = "character")
  absent <- setdiff(cols, names(t))
  if (length(absent)) {
    cli::cli_abort("{what} table is missing column{?s}: {.field {absent}}.")
  }
  lines <- readLines(path, warn = FALSE)
  data_lines <- sum(nzchar(trimws(lines)) & !startsWith(trimws(lines), "#")) -
    sum(nzchar(trimws(lines[1])))
  if (nrow(t) && nrow(t) != data_lines) {
    cli::cli_abort(c("Read {nrow(t)} row{?s} from a file with {data_lines} data line{?s}.",
                     "i" = "A row is ragged: every row needs all {length(cols)} fields."))
  }
  t[, cols, with = FALSE]
}
