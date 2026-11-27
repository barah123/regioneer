#' The CLI verb table
#'
#' The verb and subcommand names are fixed by implementation plan Stage 2.5 and must not be
#' renamed. `required` names the flags that verb cannot run without; `optional` the rest.
#'
#' Note `--neighbors`. The plan spells it that way on the command line while the R argument is
#' `neighbours`. The plan fixes the command-line name, so the spelling difference is deliberate
#' and is translated at the boundary rather than corrected in either direction.
#'
#' @return A `data.frame` of verbs, subcommands and the function each dispatches to,
#'   `unit = "verb"`.
#' @export
cli_verbs <- function() {
  set_unit(data.frame(
    verb = c("references", "panels", "panels", "assays", "resolve", "benchmark", "recommend"),
    subcommand = c("build", "validate", "suggest", "extract", NA, "run", NA),
    dispatches_to = c("references_build", "panels_validate", "panels_suggest",
                      "assays_extract", "resolve", "benchmark_run", "recommend"),
    required = c("manifest", "panels", "habitats,habitat,target,prevalence", "references,primers",
                 "panel,assays,references", "config",
                 "target,neighbors,assays,references,tolerance"),
    optional = c("", "references", "same-genus-only,max-neighbours", "",
                 "analysis-tier,habitat,tolerance,frame,prevalence-version,out,format",
                 "", "constraints,frame,prevalence-version,out,format"),
    stringsAsFactors = FALSE
  ), "verb")
}

#' Parse command line arguments
#'
#' Splits arguments into a verb, an optional subcommand and `--flag value` options. An unknown
#' flag is an error, never a silence: a flag that is accepted and ignored turns a mistyped
#' option into a wrong answer that looks like a right one.
#'
#' @param args Character vector of command line arguments.
#' @return A list with `verb`, `subcommand` and `opts`; `unit = "invocation"`.
#' @export
cli_parse <- function(args) {
  if (!is.character(args)) cli::cli_abort("{.arg args} must be a character vector.")
  v <- cli_verbs()
  if (!length(args) || args[1] %in% c("-h", "--help", "help")) {
    return(set_unit(list(verb = NA_character_, subcommand = NA_character_, opts = list()),
                    "invocation"))
  }
  verb <- args[1]
  if (!verb %in% v$verb) {
    cli::cli_abort(c("Unknown verb {.val {verb}}.",
                     "i" = "Valid verbs: {.val {unique(v$verb)}}.",
                     "i" = "The verb set is fixed by implementation plan Stage 2.5."))
  }
  rows <- v[v$verb == verb, , drop = FALSE]
  takes_sub <- !all(is.na(rows$subcommand))
  rest <- args[-1]
  sub <- NA_character_
  if (takes_sub) {
    if (!length(rest) || startsWith(rest[1], "-")) {
      cli::cli_abort(c("Verb {.val {verb}} needs a subcommand.",
                       "i" = "Valid: {.val {stats::na.omit(rows$subcommand)}}."))
    }
    sub <- rest[1]
    rest <- rest[-1]
    if (!sub %in% rows$subcommand) {
      cli::cli_abort(c("Unknown subcommand {.val {sub}} for verb {.val {verb}}.",
                       "i" = "Valid: {.val {stats::na.omit(rows$subcommand)}}."))
    }
  } else if (length(rest) && !startsWith(rest[1], "-")) {
    cli::cli_abort(c("Verb {.val {verb}} takes no subcommand, but got {.val {rest[1]}}.",
                     "i" = "Usage: {.code regioneer {verb} --flag value}."))
  }

  row <- if (takes_sub) rows[rows$subcommand == sub, , drop = FALSE] else rows
  allowed <- unlist(strsplit(paste(row$required, row$optional, sep = ","), ",", fixed = TRUE))
  allowed <- allowed[nzchar(allowed)]

  opts <- list()
  i <- 1L
  while (i <= length(rest)) {
    a <- rest[i]
    if (!startsWith(a, "--")) {
      cli::cli_abort(c("Expected a {.code --flag}, got {.val {a}}.",
                       "i" = "Every option is {.code --name value}."))
    }
    nm <- sub("^--", "", a)
    if (grepl("=", nm, fixed = TRUE)) {
      val <- sub("^[^=]*=", "", nm)
      nm <- sub("=.*$", "", nm)
    } else {
      if (i == length(rest) || startsWith(rest[i + 1L], "--")) {
        cli::cli_abort(c("Flag {.code --{nm}} has no value.",
                         "i" = "A flag with no value is not treated as TRUE; say what you mean."))
      }
      val <- rest[i + 1L]
      i <- i + 1L
    }
    if (!nm %in% allowed) {
      cli::cli_abort(c("Unknown flag {.code --{nm}} for {.val {paste(stats::na.omit(c(verb, sub)), collapse = ' ')}}.",
                       "i" = "Accepted: {.code {paste0('--', allowed)}}.",
                       "i" = "An accepted-and-ignored flag turns a typo into a wrong answer."))
    }
    if (nm %in% names(opts)) cli::cli_abort("Flag {.code --{nm}} given twice.")
    opts[[nm]] <- val
    i <- i + 1L
  }

  need <- unlist(strsplit(row$required, ",", fixed = TRUE))
  need <- need[nzchar(need)]
  absent <- need[!need %in% names(opts)]
  if (length(absent)) {
    cli::cli_abort(c(
      "{.val {paste(stats::na.omit(c(verb, sub)), collapse = ' ')}} is missing required flag{?s}: {.code {paste0('--', absent)}}.",
      "i" = if ("tolerance" %in% absent) {
        "There is no default tolerance: it is a threshold and traces to a numbered decision (D28 records 0.01)."
      } else {
        "No required flag has a default; the command does not guess an input."
      }))
  }
  set_unit(list(verb = verb, subcommand = sub, opts = opts), "invocation")
}

#' Usage text
#'
#' @return A character vector, one line per usage line, `unit = "verb"`.
#' @export
cli_usage <- function() {
  v <- cli_verbs()
  l <- c("regioneer - can these organisms be told apart, and if the reference data is too thin",
         "            to say, refuse and say why.", "", "Usage:")
  for (i in seq_len(nrow(v))) {
    req <- unlist(strsplit(v$required[i], ",", fixed = TRUE))
    req <- req[nzchar(req)]
    l <- c(l, sprintf("  regioneer %-10s %-9s %s", v$verb[i],
                      if (is.na(v$subcommand[i])) "" else v$subcommand[i],
                      paste0("--", req, " <value>", collapse = " ")))
  }
  set_unit(c(l, "",
             "Every verdict carries the caveats required by numbered decisions; see the report.",
             "The refusal rule is not frozen (D29 sets the freeze at Stage 6's exit), so every",
             "run warns and no verdict may be used in a locked evaluation."), "verb")
}

# ---- input readers ---------------------------------------------------------------------------

cli_read_panel <- function(path) {
  if (!file.exists(path)) cli::cli_abort("Panel file not found: {.path {path}}.")
  y <- yaml::read_yaml(path)
  need <- c("target", "neighbours")
  absent <- need[!need %in% names(y)]
  if (length(absent)) {
    cli::cli_abort(c("Panel file is missing key{?s}: {.field {absent}}.",
                     "i" = "A panel is one target plus its neighbours; neither is optional."))
  }
  panel(as.character(y$target), as.character(unlist(y$neighbours)),
        habitat = if (is.null(y$habitat)) NA_character_ else as.character(y$habitat),
        neighbour_source = if (is.null(y$neighbour_source)) "declared" else y$neighbour_source)
}

cli_read_assays <- function(path) {
  if (!file.exists(path)) cli::cli_abort("Assay file not found: {.path {path}}.")
  y <- yaml::read_yaml(path)
  if (!is.null(names(y))) y <- list(y)          # a single assay, not a list of them
  if (!length(y)) cli::cli_abort("Assay file lists no assays.")
  lapply(seq_along(y), function(i) {
    a <- y[[i]]
    need <- c("name", "forward", "reverse")
    absent <- need[!need %in% names(a)]
    if (length(absent)) {
      cli::cli_abort("Assay {i} is missing key{?s}: {.field {absent}}.")
    }
    args <- list(name = as.character(a$name), forward = as.character(a$forward),
                 reverse = as.character(a$reverse))
    for (k in c("strand_policy", "trim_rule", "read_layout")) {
      if (!is.null(a[[k]])) args[[k]] <- as.character(a[[k]])
    }
    for (k in c("read_length", "min_merge_overlap")) {
      if (!is.null(a[[k]])) args[[k]] <- as.integer(a[[k]])
    }
    do.call(assay, args)
  })
}

cli_read_references <- function(path) {
  if (!file.exists(path)) cli::cli_abort("Reference file not found: {.path {path}}.")
  reference_store(data.table::fread(path, sep = "\t", na.strings = NULL,
                                    colClasses = "character"))
}

# Without --out the result goes to the terminal, and it goes to the two streams a command line
# expects: the rows as TSV on stdout so `regioneer resolve > rows.tsv` captures them, and the
# human summary on stderr, where cli already writes. A command that computes an answer and then
# says nothing at all is indistinguishable from one that silently failed.
cli_emit <- function(res) {
  d <- as.data.frame(res)
  utils::write.table(d, file = stdout(), sep = "\t", quote = FALSE, row.names = FALSE,
                     na = "NA")
  print(res)
  invisible(res)
}

# A primer table is one oligo per row with a direction (primer_columns()); an assay is a pair.
#
# The pairing key is `expected_span`, and it is forced by the schema rather than chosen. `name`
# cannot pair: primers_load() refuses a name that maps to more than one sequence, so a forward
# and a reverse oligo can never share one. The shipped fixture names them individually - 515F
# and 806R - with `expected_span = "V4"` shared. That field is the only one grouping oligos into
# an amplicon, so it is the assay's identity and its name.
#
# A span with more than one forward or reverse oligo is a real ambiguity between primer variants
# and is reported, not resolved: picking one would be choosing a method.
cli_assays_from_primers <- function(p) {
  d <- as.data.frame(p)
  dir <- toupper(substr(d$direction, 1L, 1L))
  out <- lapply(unique(d$expected_span), function(sp) {
    i <- d$expected_span == sp
    f <- d$sequence[i & dir == "F"]
    r <- d$sequence[i & dir == "R"]
    if (length(f) != 1L || length(r) != 1L) {
      cli::cli_abort(c(
        "Span {.val {sp}} has {length(f)} forward and {length(r)} reverse oligo{?s}.",
        "i" = "An assay is one forward and one reverse paired on {.field expected_span}.",
        "i" = "Oligos present: {.val {d$name[i]}}. Choosing between primer variants is not this function's decision."))
    }
    assay(sp, f, r)
  })
  if (!length(out)) cli::cli_abort("Primer table yielded no assays.")
  out
}

# One value or an abort. A store carrying two taxonomy versions has no single one to report, and
# picking one would be exactly the silent-supersede failure D47 exists to catch.
cli_one <- function(x, field) {
  u <- unique(as.character(x))
  u <- u[!is.na(u) & nzchar(u)]
  if (length(u) != 1L) {
    cli::cli_abort(c("The reference store carries {length(u)} value{?s} for {.field {field}}: {.val {u}}.",
                     "i" = "One report states one {field}; choosing between them is not this function's decision."))
  }
  u
}

# ---- dispatch ---------------------------------------------------------------------------------

#' Command line verb dispatch
#'
#' The verb set is fixed by implementation plan Stage 2.5 and must not be renamed:
#'
#' ```
#' regioneer references build    --manifest accessions.tsv
#' regioneer panels     validate --panels panels.tsv
#' regioneer panels     suggest  --habitats h.tsv --habitat infant_gut --target TAXON --prevalence 0.25
#' regioneer assays     extract  --references refs.tsv --primers primers.tsv
#' regioneer resolve             --panel panel.yaml --assays assays.yaml --references refs.tsv
#' regioneer benchmark  run      --config study.yaml
#' regioneer recommend           --target TAXON --neighbors ids.txt --references refs.tsv --tolerance 0.01
#' ```
#'
#' @section Verdicts are opt-in, as a group:
#'
#' `resolve` returns a table with verdicts **unassigned**, which is what [resolve()] itself
#' returns. Assigning a verdict needs the refusal rule, which is keyed on tier and habitat (D43),
#' and a tolerance. Those three flags are therefore all-or-none: give all of `--analysis-tier`,
#' `--habitat` and `--tolerance` and [abstain()] runs; give none and the table comes back
#' honestly unassigned. Giving some is an error rather than a partial application, because a
#' rule applied with a guessed key is not the rule.
#'
#' @section Provenance the command can and cannot derive:
#'
#' `--out` writes a report, which needs D21's provenance fields. The reference source, retrieval
#' date and reference-side taxonomy version are read from the store itself, and a store carrying
#' two values for any of them is an error rather than a choice. The frame and the prevalence-side
#' taxonomy version are not in the store, so `--frame` and `--prevalence-version` are required
#' whenever `--out` is given.
#'
#' @param args Character vector of command line arguments.
#' @return Invisibly, the result of the dispatched verb. With no arguments or `--help`, the
#'   usage text is printed and returned invisibly.
#' @seealso [cli_parse()], [cli_verbs()], [cli_usage()]
#' @export
cli_main <- function(args = commandArgs(trailingOnly = TRUE)) {
  p <- cli_parse(args)
  if (is.na(p$verb)) {
    u <- cli_usage()
    cat(u, sep = "\n")
    return(invisible(set_unit(u, "verb")))
  }
  o <- p$opts
  key <- paste(stats::na.omit(c(p$verb, p$subcommand)), collapse = " ")

  out <- switch(key,
    "references build" = references_build(o$manifest),
    "panels validate" = cli_do_panels_validate(o),
    "panels suggest" = panels_suggest(
      habitats = habitats_load(o$habitats), habitat = o$habitat,
      target = o$target, prevalence = cli_num(o$prevalence, "prevalence"),
      same_genus_only = identical(o[["same-genus-only"]], "true"),
      max_neighbours = if (is.null(o[["max-neighbours"]])) NULL else {
        as.integer(cli_num(o[["max-neighbours"]], "max-neighbours"))
      }),
    "assays extract" = assays_extract(cli_read_references(o$references),
                                      cli_assays_from_primers(primers_load(o$primers))),
    "benchmark run" = benchmark_run(o$config),
    "resolve" = cli_do_resolve(o),
    "recommend" = cli_do_recommend(o),
    cli::cli_abort("Internal: no dispatch for {.val {key}}.")
  )
  invisible(out)
}

cli_num <- function(x, field) {
  v <- suppressWarnings(as.numeric(x))
  if (is.na(v)) cli::cli_abort("{.code --{field}} must be a number, not {.val {x}}.")
  v
}

cli_provenance <- function(o, store, analysis_tier, habitat) {
  for (f in c("frame", "prevalence-version")) {
    if (is.null(o[[f]])) {
      cli::cli_abort(c("{.code --out} needs {.code --{f}}.",
                       "i" = "D21: a number without its frame and taxonomy version is not evidence.",
                       "i" = "It is not in the reference store, so it cannot be derived."))
    }
  }
  d <- as.data.frame(store)
  list(frame = o$frame, analysis_tier = analysis_tier, habitat = habitat,
       taxonomy_version_prevalence = o[["prevalence-version"]],
       taxonomy_version_reference = cli_one(d$taxonomy_version, "taxonomy_version"),
       reference_source = cli_one(d$source, "source"),
       retrieval_date = cli_one(d$retrieval_date, "retrieval_date"))
}

cli_do_panels_validate <- function(o) {
  store <- if (is.null(o$references)) NULL else cli_read_references(o$references)
  pnls <- panels_validate(o$panels, store)
  cli::cli_alert_success("{length(pnls)} panel{?s} valid.")
  if (is.null(store)) {
    cli::cli_alert_info("No {.code --references} given, so members were not reconciled against a reference store.")
  }
  for (nm in names(pnls)) print(pnls[[nm]])
  pnls
}

cli_do_resolve <- function(o) {
  pnl <- cli_read_panel(o$panel)
  ays <- cli_read_assays(o$assays)
  store <- cli_read_references(o$references)
  res <- resolve(pnl, ays, store)

  grp <- c("analysis-tier", "habitat", "tolerance")
  given <- grp[!vapply(grp, function(g) is.null(o[[g]]), logical(1))]
  if (length(given) && length(given) < 3L) {
    cli::cli_abort(c(
      "Assigning verdicts needs all of {.code --analysis-tier}, {.code --habitat} and {.code --tolerance}; got {.code {paste0('--', given)}}.",
      "i" = "The refusal rule is keyed on analysis_tier and habitat (D43), and a rule applied with a guessed key is not the rule.",
      "i" = "Omit all three to get the table with verdicts honestly unassigned."))
  }
  if (length(given) == 3L) {
    res <- abstain(res, o[["analysis-tier"]], o$habitat,
                   tolerance = cli_num(o$tolerance, "tolerance"))
  }
  if (!is.null(o$out)) {
    if (length(given) < 3L) {
      cli::cli_abort(c("{.code --out} needs verdicts, so it needs {.code --analysis-tier}, {.code --habitat} and {.code --tolerance}.",
                       "i" = "A report of unassigned verdicts states that the rule has not run; it is not reportable."))
    }
    report_write(res, o$out, format = if (is.null(o$format)) "json" else o$format,
                 provenance = cli_provenance(o, store, o[["analysis-tier"]], o$habitat))
    cli::cli_alert_success("Wrote {.path {o$out}}.")
  } else {
    cli_emit(res)
  }
  res
}

cli_do_recommend <- function(o) {
  if (!file.exists(o$neighbors)) cli::cli_abort("Neighbour list not found: {.path {o$neighbors}}.")
  nb <- trimws(readLines(o$neighbors, warn = FALSE))
  nb <- nb[nzchar(nb)]
  if (!length(nb)) cli::cli_abort("Neighbour list {.path {o$neighbors}} is empty.")
  store <- cli_read_references(o$references)
  # --neighbors is the plan's command-line spelling; the R argument is `neighbours`. Translated
  # here rather than renamed in either place.
  pnl <- panel(o$target, nb)
  feasible <- NULL
  if (!is.null(o$constraints)) {
    if (!file.exists(o$constraints)) {
      cli::cli_abort("Constraints file not found: {.path {o$constraints}}.")
    }
    y <- yaml::read_yaml(o$constraints)
    if (is.null(y$feasible_assays)) {
      cli::cli_abort(c("Constraints file has no {.field feasible_assays}.",
                       "i" = "An empty constraints file would silently constrain nothing."))
    }
    feasible <- as.character(unlist(y$feasible_assays))
  }
  out <- recommend(pnl, cli_read_assays(o$assays), store,
                   tolerance = cli_num(o$tolerance, "tolerance"), feasible = feasible)
  if (is.null(o$out)) {
    cli_emit(out$resolvability)
    cli::cli_text("tie set: {.val {out$tie_set}}")
    cli::cli_text("excluded by constraints: {out$n_excluded_by_constraints}")
  } else {
    report_write(out$resolvability, o$out,
                 format = if (is.null(o$format)) "json" else o$format,
                 provenance = cli_provenance(o, store, NA_character_, NA_character_))
    cli::cli_alert_success("Wrote {.path {o$out}}.")
  }
  out
}

#' Run a benchmark study from a configuration file
#'
#' @param config Path to a study configuration file.
#' @return Invisibly, the study results.
#' @export
benchmark_run <- function(config) {
  not_implemented("A2.9", "Run a benchmark study from a configuration file, honouring the frozen split manifest")
}
