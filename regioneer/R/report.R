#' Provenance fields every report must carry
#'
#' A report that cannot say which frame, which taxonomy version and which rule produced it is
#' not evidence. D21 records why this is enforced rather than trusted: the complete-genome
#' counts underpinning D20 were computed, used to argue for removing an entire analysis, then
#' written only to a temporary directory and lost within hours.
#'
#' Fields split into two groups. **Caller-supplied** facts the package cannot know, and
#' **derived** facts the package reads from the data or itself, so that a number is never told
#' to the writer twice and cannot disagree with itself.
#'
#' @param which `"required"` for the caller-supplied fields, `"derived"` for the rest, or
#'   `"all"`.
#' @return A character vector of field names.
#' @export
report_provenance_fields <- function(which = c("required", "derived", "all")) {
  which <- match.arg(which)
  req <- c("frame", "analysis_tier", "habitat", "taxonomy_version_prevalence",
           "taxonomy_version_reference", "reference_source", "retrieval_date")
  der <- c("tolerance", "rule_id", "rule_status", "rule_digest", "rule_digest_algorithm",
           "rule_frozen", "bound_claimed", "package_version", "generated")
  switch(which, required = req, derived = der, all = c(req, der))
}

#' Caveats that must appear in every output
#'
#' Held as data rather than written into prose in several places, for the same reason the
#' refusal rule is a table: a caveat expressed once can be verified as unchanged, and a caveat
#' repeated across call sites cannot.
#'
#' Each entry names the decision that requires it. None is optional and none is shortened at a
#' call site.
#'
#' @return A named character vector, `unit = "report"`.
#' @export
report_caveats <- function() {
  set_unit(c(
    tolerance_unit = paste(
      "D59: D13's 10% maximum rate of wrong 'resolvable' verdicts is a PER-DEPTH rate.",
      "Measured out of sample, this rule is at the tolerance at its threshold depth and below",
      "it at every greater depth. It is not stated to clear D13: at depth 13 the margin is 0.2",
      "points on an effective sample of order 140 independent cells, so the interval spans 10%",
      "and the result is inconclusive."),
    pooled_is_descriptive = paste(
      "D59: any pooled error rate across depths is reported descriptively and is not the",
      "guarantee. This rule abstains on every draw below its threshold depth, so a pooled rate",
      "is earned partly by declining to answer rather than by answering better."),
    no_margin = paste(
      "D57: no margin is applied to the collision deficit. Both candidate bound forms are",
      "margins on the unseen-mass estimator, which has descended to Tier 2 of the D9 ladder, so",
      "neither is adopted."),
    depth_does_not_transport = paste(
      "D50: the reference depth a panel needs to reach tolerance varies 25-fold across taxa (5",
      "to 125, median 15) and tracks the taxon's collision frequency rather than how well",
      "sampled it is (r = -0.19). The shipped rule does not read that variation. This is a",
      "standing, unaddressed limitation of this version."),
    fixed_value_is_wrong_form = paste(
      "D49: the data does not say 13 is wrong and 72 right, it says both fixed values are the",
      "wrong form. The depth fields are a fixed-value form and every rule row is provisional."),
    over_refusal_ungoverned = paste(
      "D60: over-refusal - a panel the observed data would have called correctly where the rule",
      "declined to answer - has NO declared tolerance. It is reported, not bounded. On the",
      "brucella block at depths 2 to 12 the fixed rule refuses unnecessarily in 99.0% of cases",
      "it could have served correctly."),
    secondary_tolerance = paste(
      "D60: the rate of wrong 'not resolvable' verdicts is reported against a secondary",
      "tolerance of 25%, per depth, explicitly subordinate to D13 and reported rather than",
      "guaranteed. Refusals whose reason is a shared reference taxon are excluded from its",
      "denominator (D65), because such a refusal is correct at that reference resolution and",
      "cannot be wrong."),
    keying_statistic_provisional = paste(
      "D62 and D29: the abstention rule's keying statistic is min_depth, the selection is",
      "PROVISIONAL and is frozen at the exit of Stage 6. Both candidate statistics are reported",
      "for every habitat as a standing sensitivity; neither is presented alone."),
    research_values = paste(
      "Implementation plan section 15: the proposed thresholds of target compatibility >= 0.95",
      "and calibrated lower-confidence U >= 0.90 are PROPOSED RESEARCH VALUES, NOT DIAGNOSTIC",
      "STANDARDS."),
    coverage_pairing = paste(
      "D27: no coverage figure appears without its worst fold or split beside it. A1.3's",
      "depth-keyed one-sided bound has median coverage 0.9507 over 1,000 splits with a worst",
      "split of 0.6803."),
    leakage = paste(
      "D11: every accuracy is reported beside B2's exact-match score. An evaluation whose",
      "train/test exact-sequence overlap has not been measured and reported supports no",
      "generalisation claim (Gate 6)."),
    zero_vs_missing = paste(
      "D66: every count distinguishes a measured zero from a failed query. A count of zero in",
      "this report asserts that the query succeeded and returned nothing.")
  ), "report")
}

#' Write the provenance record and report
#'
#' Writes a report from an [abstain()] result. Every row carries `min_depth`, per implementation
#' plan Stage 2.3 rule 8, including rows where the assay failed outright: the reader must always
#' be able to see how thin the evidence behind a verdict was.
#'
#' **The writer refuses rather than degrades.** A missing provenance field, a table that has not
#' been through [abstain()], or a row without `min_depth` stops the write. A report that silently
#' omits its frame is worse than no report, because it looks like evidence.
#'
#' @param res A table from [abstain()].
#' @param path Output path. The file is overwritten.
#' @param format One of `"json"`, `"markdown"` or `"html"`.
#' @param provenance A named list supplying [report_provenance_fields()]`("required")`. The
#'   derived fields are read from `res` and from the package and must not be supplied here.
#' @param prov A provenance block from [report_provenance()]. Required on the low-level
#'   formatters: there is no default, because a provenance block cannot be derived and a default
#'   that always fails would read as one that sometimes works.
#' @return The path written, invisibly, with `unit = "file"`.
#' @seealso [report_provenance_fields()], [report_caveats()], [abstain()]
#' @export
report_write <- function(res, path, format = c("json", "markdown", "html"),
                         provenance = list()) {
  format <- match.arg(format)
  if (!is.character(path) || length(path) != 1L || !nzchar(path)) {
    cli::cli_abort("{.arg path} must be a single non-empty file path.")
  }
  prov <- report_provenance(res, provenance)
  body <- switch(format,
                 json = report_as_json(res, prov),
                 markdown = report_as_markdown(res, prov),
                 html = report_as_html(res, prov))
  writeLines(body, path, useBytes = TRUE)
  set_unit(invisible(path), "file")
}

#' Assemble a report's provenance block
#'
#' @param res A table from [abstain()].
#' @param provenance Caller-supplied fields.
#' @return A named list, `unit = "report"`.
#' @export
report_provenance <- function(res, provenance = list()) {
  if (!inherits(res, "resolvability")) {
    cli::cli_abort(c("{.arg res} must be a {.cls resolvability}.",
                     "i" = "Pass the result of {.fn abstain}, not a bare data frame."))
  }
  need <- c("verdict", "reason", "reason_class", "in_secondary_denominator",
            "rule_id", "rule_status", "tolerance", "min_depth")
  absent <- setdiff(need, names(res))
  if (length(absent)) {
    cli::cli_abort(c("{.arg res} is missing column{?s}: {.field {absent}}.",
                     "i" = "A report is written from an {.fn abstain} result, not from {.fn resolve}."))
  }
  if (anyNA(res$verdict)) {
    cli::cli_abort(c("{.arg res} has a row with no verdict.",
                     "i" = "An unassigned verdict means the rule has not run; it is not reportable."))
  }
  # Stage 2.3 rule 8, checked here as well as in resolve(), because this is the last point
  # before the number leaves the package.
  if (anyNA(res$min_depth)) {
    cli::cli_abort("{.field min_depth} is missing on an output row (Stage 2.3 rule 8).")
  }
  req <- report_provenance_fields("required")
  if (!is.list(provenance) || (length(provenance) && is.null(names(provenance)))) {
    cli::cli_abort("{.arg provenance} must be a named list.")
  }
  missing <- req[!req %in% names(provenance)]
  if (length(missing)) {
    cli::cli_abort(c("{.arg provenance} is missing required field{?s}: {.field {missing}}.",
                     "i" = "D21: a number without its inputs, method and retrieval date is not evidence.",
                     "i" = "These cannot be derived; the package does not know them."))
  }
  blank <- req[vapply(req, function(f) {
    v <- provenance[[f]]
    is.null(v) || length(v) != 1L || is.na(v) || !nzchar(as.character(v))
  }, logical(1))]
  if (length(blank)) {
    cli::cli_abort(c("{.arg provenance} leaves required field{?s} blank: {.field {blank}}.",
                     "i" = "A blank provenance field is not better than an absent one."))
  }
  derived <- report_provenance_fields("derived")
  supplied <- intersect(derived, names(provenance))
  if (length(supplied)) {
    cli::cli_abort(c("{.arg provenance} supplies derived field{?s}: {.field {supplied}}.",
                     "i" = "These are read from {.arg res} and from the package.",
                     "i" = "A number told to the writer twice can disagree with itself (D21)."))
  }

  tol <- unique(res$tolerance)
  if (length(tol) != 1L) {
    cli::cli_abort(c("{.arg res} mixes {length(tol)} tolerances: {.val {tol}}.",
                     "i" = "One report states one tolerance; a mixed table has no single one to state."))
  }
  fr <- refusal_rule_frozen()
  # D28 records that a calibrated one-sided lower bound EXISTS. Whether this report's verdicts
  # read one is a different question, and the honest answer is read off the table rather than
  # inherited from D28: abstain() compares the observed deficit alone (D57).
  bound <- if (all(is.na(res$lower))) {
    "none claimed: no lower bound is carried on any row, and the verdict compares the observed deficit alone (D57)"
  } else {
    "a lower bound is carried in the `lower` column, but the verdict does not read it: abstain() compares the observed deficit alone (D57)"
  }
  out <- c(provenance[req], list(
    tolerance = tol,
    rule_id = paste(unique(res$rule_id), collapse = ", "),
    rule_status = paste(unique(res$rule_status), collapse = ", "),
    rule_digest = unname(fr$actual),
    rule_digest_algorithm = refusal_rule_algorithm(),
    rule_frozen = if (fr$frozen) "yes" else paste0("no: ", fr$reason),
    bound_claimed = bound,
    package_version = as.character(utils::packageVersion("regioneer")),
    generated = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")))
  set_unit(out[report_provenance_fields("all")], "report")
}

# Verdict and reason-class counts, with D60's two denominators kept apart.
report_counts <- function(res) {
  s <- abstain_summary(res)
  list(n_rows = s$n_rows,
       unit_of_analysis = unit_of(res),
       verdicts = as.list(s$verdicts),
       reason_classes = as.list(s$reason_classes),
       n_not_resolvable = s$n_not_resolvable,
       n_in_secondary_denominator = s$n_in_secondary_denominator,
       n_excluded_taxonomic = s$n_excluded_taxonomic,
       min_depth_range = c(min(res$min_depth), max(res$min_depth)))
}

#' @rdname report_write
#' @export
report_as_json <- function(res, prov) {
  d <- as.data.frame(res)
  jsonlite::toJSON(list(provenance = prov, caveats = as.list(report_caveats()),
                        summary = report_counts(res), rows = d),
                   pretty = TRUE, auto_unbox = TRUE, na = "null", digits = 10)
}

#' @rdname report_write
#' @export
report_as_markdown <- function(res, prov) {
  cav <- report_caveats()
  cnt <- report_counts(res)
  l <- c("# Regioneer resolvability report", "",
         sprintf("Unit of analysis: **%s**. Frame: **%s**. %d row%s.",
                 cnt$unit_of_analysis, prov$frame, cnt$n_rows,
                 if (cnt$n_rows == 1L) "" else "s"),
         "", "## Provenance", "", "| field | value |", "| --- | --- |")
  for (f in names(prov)) l <- c(l, sprintf("| `%s` | %s |", f, as.character(prov[[f]])))
  l <- c(l, "", "## Verdicts", "", "| verdict | n |", "| --- | ---: |")
  for (v in names(cnt$verdicts)) l <- c(l, sprintf("| %s | %d |", v, cnt$verdicts[[v]]))
  l <- c(l, "", "| reason class | n |", "| --- | ---: |")
  for (v in names(cnt$reason_classes)) {
    l <- c(l, sprintf("| `%s` | %d |", v, cnt$reason_classes[[v]]))
  }
  l <- c(l, "",
         sprintf(paste("Of %d `not_resolvable` verdict%s, **%d enter D60's secondary-tolerance",
                       "denominator** and %d %s excluded as a shared reference taxon (D65)."),
                 cnt$n_not_resolvable, if (cnt$n_not_resolvable == 1L) "" else "s",
                 cnt$n_in_secondary_denominator, cnt$n_excluded_taxonomic,
                 if (cnt$n_excluded_taxonomic == 1L) "is" else "are"),
         "", "## Rows", "",
         "| panel | assay | min_depth | target_depth | neighbour_depth | ceiling | verdict | reason class | reason |",
         "| --- | --- | ---: | ---: | ---: | ---: | --- | --- | --- |")
  for (i in seq_len(nrow(res))) {
    l <- c(l, sprintf("| %s | %s | %s | %s | %s | %s | %s | `%s` | %s |",
                      res$panel[i], res$assay[i], fmt_num(res$min_depth[i]),
                      fmt_num(res$target_depth[i]), fmt_num(res$neighbour_depth[i]),
                      fmt_num(res$ceiling[i], 4), res$verdict[i], res$reason_class[i],
                      res$reason[i]))
  }
  l <- c(l, "", "## Caveats", "",
         "Every caveat below is required by a numbered decision and none is optional.", "")
  for (f in names(cav)) l <- c(l, sprintf("- **`%s`** \u2014 %s", f, cav[[f]]))
  l
}

# "missing" rather than an empty cell or a zero: D66 forbids a count that cannot be told apart
# from a query that did not run, and the same applies to a depth that was never observed.
fmt_num <- function(x, dp = 0L) {
  if (length(x) != 1L || is.na(x)) return("missing")
  if (dp == 0L) format(x) else sprintf(paste0("%.", dp, "f"), x)
}

esc <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  gsub(">", "&gt;", x, fixed = TRUE)
}

#' @rdname report_write
#' @export
report_as_html <- function(res, prov) {
  cav <- report_caveats()
  cnt <- report_counts(res)
  row <- function(cells, th = FALSE) {
    tag <- if (th) "th" else "td"
    paste0("<tr>", paste0("<", tag, ">", esc(cells), "</", tag, ">", collapse = ""), "</tr>")
  }
  l <- c("<!DOCTYPE html>", "<html lang=\"en\"><head><meta charset=\"utf-8\">",
         "<title>Regioneer resolvability report</title>",
         paste("<style>body{font:14px/1.5 system-ui,sans-serif;margin:2rem;max-width:72rem}",
               "table{border-collapse:collapse;margin:1rem 0}",
               "th,td{border:1px solid #bbb;padding:.3rem .6rem;text-align:left}",
               "td:nth-child(n+3):nth-child(-n+6){text-align:right}",
               "code{background:#f2f2f2;padding:0 .2em}", "</style></head><body>"),
         "<h1>Regioneer resolvability report</h1>",
         sprintf("<p>Unit of analysis: <strong>%s</strong>. Frame: <strong>%s</strong>. %d row(s).</p>",
                 esc(cnt$unit_of_analysis), esc(prov$frame), cnt$n_rows),
         "<h2>Provenance</h2><table>", row(c("field", "value"), th = TRUE))
  for (f in names(prov)) l <- c(l, row(c(f, as.character(prov[[f]]))))
  l <- c(l, "</table>", "<h2>Verdicts</h2><table>", row(c("verdict", "n"), th = TRUE))
  for (v in names(cnt$verdicts)) l <- c(l, row(c(v, as.character(cnt$verdicts[[v]]))))
  l <- c(l, "</table><table>", row(c("reason class", "n"), th = TRUE))
  for (v in names(cnt$reason_classes)) {
    l <- c(l, row(c(v, as.character(cnt$reason_classes[[v]]))))
  }
  l <- c(l, "</table>",
         sprintf(paste0("<p>Of %d <code>not_resolvable</code> verdict(s), <strong>%d enter D60's",
                        " secondary-tolerance denominator</strong> and %d excluded as a shared",
                        " reference taxon (D65).</p>"),
                 cnt$n_not_resolvable, cnt$n_in_secondary_denominator, cnt$n_excluded_taxonomic),
         "<h2>Rows</h2><table>",
         row(c("panel", "assay", "min_depth", "target_depth", "neighbour_depth", "ceiling",
               "verdict", "reason class", "reason"), th = TRUE))
  for (i in seq_len(nrow(res))) {
    l <- c(l, row(c(res$panel[i], res$assay[i], fmt_num(res$min_depth[i]),
                    fmt_num(res$target_depth[i]), fmt_num(res$neighbour_depth[i]),
                    fmt_num(res$ceiling[i], 4), res$verdict[i], res$reason_class[i],
                    res$reason[i])))
  }
  l <- c(l, "</table>", "<h2>Caveats</h2>",
         "<p>Every caveat below is required by a numbered decision and none is optional.</p>",
         "<ul>")
  for (f in names(cav)) l <- c(l, sprintf("<li><strong>%s</strong> &mdash; %s</li>",
                                          esc(f), esc(cav[[f]])))
  c(l, "</ul>", "</body></html>")
}
