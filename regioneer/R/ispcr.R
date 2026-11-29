#' Find every binding site of an oligo on one strand
#'
#' Scans a concrete template for positions where the oligo matches under the mismatch
#' allowance and the terminal 3' policy. Matching is done without expanding the oligo, so
#' degeneracy costs nothing here (Stage 2.3 rule 7).
#'
#' @param oligo A primer sequence, 5' to 3', IUPAC allowed.
#' @param template A concrete template sequence.
#' @param max_mismatch Mismatches permitted overall.
#' @param three_prime A [three_prime_policy()], or `NULL`.
#' @param oligo_reverse_complemented Passed to [iupac_matches()]. Set `TRUE` when `oligo` is a
#'   reverse complement, so the terminal window checks the real primer's own 3' end rather than
#'   its 5' end. See [iupac_matches()] for the defect this parameter fixes (Q29).
#' @return An integer vector of 1-based start positions on `template`.
#' @export
binding_sites <- function(oligo, template, max_mismatch = 0L, three_prime = NULL,
                          oligo_reverse_complemented = FALSE) {
  b <- check_oligo(oligo)
  tpl <- toupper(as.character(template))
  n <- nchar(tpl); k <- length(b)
  if (k > n) return(integer(0))
  starts <- seq_len(n - k + 1L)
  hit <- vapply(starts, function(s) {
    iupac_matches(oligo, substr(tpl, s, s + k - 1L), max_mismatch = max_mismatch,
                  three_prime = three_prime,
                  oligo_reverse_complemented = oligo_reverse_complemented)
  }, logical(1))
  starts[hit]
}

#' In-silico PCR on one template
#'
#' Searches **both strands**: the forward primer is matched against the template as given, and
#' the reverse primer is **reverse-complemented** before matching, because that is the sequence
#' its binding site presents on the top strand (Stage 2.3 rule 7).
#'
#' The returned insert has **primer-derived bases removed** (Stage 2.3 rule 2): the oligo
#' sequence is the experimenter's, not independently observed evidence about the organism, so
#' it is excised before anything is scored. `amplicon_length` is reported as the full product
#' including primers, because that is what a laboratory measures on a gel; `insert` and
#' `insert_length` are what is scored.
#'
#' Every outcome that is not a single usable product is a **failure code**, never `NA` and
#' never a dropped row (Stage 2.3 rule 1).
#'
#' @param template A concrete template sequence.
#' @param asy An [assay].
#' @param max_mismatch Mismatches permitted per primer.
#' @param three_prime A [three_prime_policy()], or `NULL`.
#' @param min_len,max_len Permitted amplicon length. A product outside this range is
#'   `ambiguous_length`.
#' @return A one-row `data.table` carrying either an insert or a `failure_code`, with
#'   `unit = "template-assay"`.
#' @export
ispcr_one <- function(template, asy, max_mismatch = 0L, three_prime = NULL,
                      min_len = 1L, max_len = Inf) {
  validate_assay(asy)
  tpl <- toupper(as.character(template))
  fwd <- asy$forward
  rev_rc <- reverse_complement(asy$reverse)          # rule 7: reverse-complement for matching

  f_starts <- binding_sites(fwd, tpl, max_mismatch, three_prime)
  # rev_rc is a reverse complement (rule 7): its own first base is the real reverse primer's
  # 3'-most base, not its last. oligo_reverse_complemented = TRUE keeps the terminal window on
  # the real primer's own 3' end instead of silently checking its 5' end (Q29's found defect).
  r_starts <- binding_sites(rev_rc, tpl, max_mismatch, three_prime,
                            oligo_reverse_complemented = TRUE)

  # Protocol section 8.2: "record... primer mismatches by position" for every accepted
  # product. Serialised as a semicolon-separated string of 1-based positions in the real
  # primer's own 5'-to-3' coordinate ("" when exact), since this is a flat output column, not
  # an in-memory structure only this function ever reads back.
  mm_str <- function(oligo, tpl_substr, rc) {
    paste(mismatch_positions(oligo, tpl_substr, oligo_reverse_complemented = rc), collapse = ";")
  }

  res <- function(code = NA_character_, insert = NA_character_, amp_len = NA_integer_,
                  n_products = 0L, f_start = NA_integer_, r_end = NA_integer_,
                  fwd_mm = NA_character_, rev_mm = NA_character_) {
    out <- data.table::data.table(
      assay = asy$name, failure_code = code, insert = insert,
      insert_length = if (is.na(insert)) NA_integer_ else nchar(insert),
      amplicon_length = amp_len, n_products = n_products,
      forward_start = f_start, reverse_end = r_end,
      forward_mismatch_positions = fwd_mm, reverse_mismatch_positions = rev_mm)
    set_unit(out, "template-assay")
  }

  if (!length(f_starts) || !length(r_starts)) return(res("no_product"))

  fl <- nchar(fwd); rl <- nchar(asy$reverse)
  prods <- list()
  for (fs in f_starts) {
    for (rs in r_starts) {
      re <- rs + rl - 1L
      if (re <= fs) next                              # reverse site must lie downstream
      prods[[length(prods) + 1L]] <- list(f = fs, r = re, len = re - fs + 1L)
    }
  }
  if (!length(prods)) return(res("no_product"))

  in_range <- Filter(function(p) p$len >= min_len && p$len <= max_len, prods)
  if (!length(in_range)) {
    p <- prods[[which.min(vapply(prods, function(x) x$len, numeric(1)))]]
    return(res("ambiguous_length", amp_len = p$len, n_products = length(prods),
               f_start = p$f, r_end = p$r,
               fwd_mm = mm_str(fwd, substr(tpl, p$f, p$f + fl - 1L), FALSE),
               rev_mm = mm_str(rev_rc, substr(tpl, p$r - rl + 1L, p$r), TRUE)))
  }
  if (length(in_range) > 1L) {
    return(res("multiple_products", n_products = length(in_range)))
  }

  p <- in_range[[1]]
  ins_start <- p$f + fl                               # rule 2: excise the primer-derived bases
  ins_end <- p$r - rl
  fwd_mm <- mm_str(fwd, substr(tpl, p$f, p$f + fl - 1L), FALSE)
  rev_mm <- mm_str(rev_rc, substr(tpl, p$r - rl + 1L, p$r), TRUE)
  if (ins_end < ins_start) {
    return(res("insert_not_covered", amp_len = p$len, n_products = 1L,
               f_start = p$f, r_end = p$r, fwd_mm = fwd_mm, rev_mm = rev_mm))
  }
  res(insert = substr(tpl, ins_start, ins_end), amp_len = p$len, n_products = 1L,
      f_start = p$f, r_end = p$r, fwd_mm = fwd_mm, rev_mm = rev_mm)
}

#' Does the read layout cover the insert
#'
#' Applied **after** primer removal and quality trimming (Stage 2.3 rule 3). For a paired-end
#' layout the two reads must overlap by at least the assay's minimum merge overlap; a shorter
#' overlap means the middle of the insert was never sequenced. Such a configuration is
#' **rejected** as `insert_not_covered`. The unsequenced middle is never fabricated.
#'
#' @param insert_length Insert length after primer removal, in nucleotides.
#' @param asy An [assay].
#' @param trim Bases removed from each read by quality trimming, before overlap is computed.
#' @return `NA_character_` when the layout covers the insert, otherwise `"insert_not_covered"`.
#' @export
insert_covered <- function(insert_length, asy, trim = 0L) {
  validate_assay(asy)
  usable <- asy$read_length - trim
  if (usable <= 0L) return("insert_not_covered")
  if (asy$read_layout == "SE") {
    return(if (usable >= insert_length) NA_character_ else "insert_not_covered")
  }
  overlap <- 2L * usable - insert_length
  if (overlap >= asy$min_merge_overlap) NA_character_ else "insert_not_covered"
}

#' In-silico PCR across a reference store
#'
#' Runs [ispcr_one()] for every 16S copy in `store` and applies the read-layout check of
#' [insert_covered()] to each product. Every copy produces exactly one row, whether or not it
#' amplified, so the output row count always equals the input copy count: a failure is a value,
#' not an absence (Stage 2.3 rule 1).
#'
#' @param store A [reference_store].
#' @param asy An [assay].
#' @param max_mismatch Mismatches permitted per primer.
#' @param three_prime A [three_prime_policy()], or `NULL`.
#' @param trim Bases removed from each read by quality trimming.
#' @param min_len,max_len Permitted amplicon length.
#' @return An [observation] table, one row per (genome, copy, assay).
#' @export
ispcr <- function(store, asy, max_mismatch = 0L, three_prime = NULL, trim = 0L,
                  min_len = 1L, max_len = Inf) {
  validate_reference_store(store)
  validate_assay(asy)
  d <- data.table::as.data.table(store)
  rows <- lapply(seq_len(nrow(d)), function(i) {
    r <- ispcr_one(d$seq[i], asy, max_mismatch = max_mismatch, three_prime = three_prime,
                   min_len = min_len, max_len = max_len)
    if (is.na(r$failure_code)) {
      cov <- insert_covered(r$insert_length, asy, trim = trim)
      if (!is.na(cov)) {                              # rule 3: reject, never fabricate
        r$failure_code <- cov
        r$insert <- NA_character_
        r$insert_length <- NA_integer_
      }
    }
    data.table::data.table(genome = d$genome[i], copy_id = d$copy_id[i],
                           species = d$species[i], assay = r$assay,
                           insert = r$insert, failure_code = r$failure_code,
                           insert_length = r$insert_length,
                           amplicon_length = r$amplicon_length, n_products = r$n_products,
                           forward_mismatch_positions = r$forward_mismatch_positions,
                           reverse_mismatch_positions = r$reverse_mismatch_positions)
  })
  out <- data.table::rbindlist(rows)
  obs <- observation(out)
  extra <- setdiff(names(out), names(obs))
  for (e in extra) obs[[e]] <- out[[e]]
  validate_observation(obs)
  obs
}

#' Summarise amplification outcomes
#'
#' Reports how many copies amplified and how many fell into each failure code. Failure codes
#' with a count of zero are listed, so a reader sees which failures did not occur rather than
#' inferring it from an absence.
#'
#' @param obs An [observation] table.
#' @return A `data.table` of outcome and count, with `unit = "genome-copy-assay"`.
#' @export
ispcr_summary <- function(obs) {
  validate_observation(obs)
  d <- data.table::as.data.table(obs)
  counts <- vapply(failure_codes(), function(f) sum(!is.na(d$failure_code) & d$failure_code == f),
                   integer(1))
  out <- data.table::data.table(
    outcome = c("amplified", failure_codes()),
    n = c(sum(is.na(d$failure_code)), unname(counts)))
  out[, "fraction" := n / sum(n)]
  set_unit(out[], "genome-copy-assay")
}

#' Run every assay against a reference store
#'
#' @param store A [reference_store].
#' @param assays A list of [assay] objects.
#' @param ... Passed to [ispcr()].
#' @return One [observation] table stacked across assays.
#' @export
assays_extract <- function(store, assays, ...) {
  if (!length(assays)) cli::cli_abort("{.arg assays} must contain at least one assay.")
  # NOT `rbindlist(...) |> observation()`. Each ispcr() call already returns a classed
  # <observation> carrying more than observation_columns() - species, insert_length,
  # amplicon_length, n_products. rbindlist() silently drops the class and observation() alone
  # would then drop those extra columns rather than restoring them, losing `species` from
  # EVERY call to this function regardless of how many assays were passed. Found 25 November
  # 2026 while tracing the same defect in results/a3_1/run_five_habitats.R's observation cache;
  # the existing test here checked nrow() and $assay, never $species, which is how it shipped.
  observation_rbind(lapply(assays, function(a) ispcr(store, a, ...)))
}


#' Combine several observation tables into one, keeping the class and every column
#'
#' `data.table::rbindlist()` on a list of [observation] tables returns a bare `data.table`: it
#' drops the `observation` class, because `rbindlist()` has no reason to know that class exists.
#' That loss is invisible until the combined table reaches a step that requires an
#' `<observation>` - `resolve()`'s collision-building path - so a caller who checks the result
#' informally (`nrow()`, a few columns) sees nothing wrong.
#'
#' [observation()] itself cannot repair this: it keeps only [observation_columns()] and would
#' drop `species` and the rest of what [ispcr()] actually returns. This mirrors [ispcr()]'s own
#' pattern instead - build the required columns, then re-attach whatever else was there.
#'
#' @param tables A list of [observation] tables with identical columns.
#' @return One [observation] table, `unit = "genome-copy-assay"`.
#' @export
observation_rbind <- function(tables) {
  if (!length(tables)) cli::cli_abort("{.arg tables} must contain at least one table.")
  out <- data.table::rbindlist(lapply(tables, data.table::as.data.table))
  obs <- observation(out)
  extra <- setdiff(names(out), names(obs))
  for (e in extra) obs[[e]] <- out[[e]]
  validate_observation(obs)
  obs
}

#' Pre-compute observations once per assay over a whole store
#'
#' [ispcr()] is row-wise over the store and independent of any panel, so when many overlapping
#' panels are resolved against one store the same sequences are otherwise scanned once per panel.
#' This runs each assay once and returns a cache for [resolve()]'s `observations` argument.
#'
#' It is a memoisation and nothing else: `resolve()` restricts the cache to each panel's members,
#' which reproduces a fresh run on that subset exactly. See the note on `observations` in
#' [resolve()] for the measured redundancy it removes.
#'
#' @param store A [reference_store()].
#' @param assays A list of [assay] objects.
#' @param ... Passed to [ispcr()]. **The same arguments must be used here as would have been
#'   passed to `resolve()`**, since a cache built with different PCR settings is a different
#'   measurement.
#' @return A named list of [observation] tables, one per assay name, `unit = "assay"`.
#' @export
ispcr_cache <- function(store, assays, ...) {
  validate_reference_store(store)
  if (!length(assays)) cli::cli_abort("{.arg assays} must contain at least one assay.")
  nm <- vapply(assays, function(a) a$name, character(1))
  if (anyDuplicated(nm)) cli::cli_abort("Two assays share the name {.val {nm[duplicated(nm)]}}.")
  out <- lapply(assays, function(a) ispcr(store, a, ...))
  names(out) <- nm
  set_unit(out, "assay")
}
