# A2.9 - cli.R, verb dispatch. The verb and subcommand names are fixed by implementation plan
# Stage 2.5 and the test guards them against renaming. The parser's rule is that an unknown flag
# is an error, never a silence: a flag accepted and ignored turns a typo into a wrong answer
# that looks like a right one.

F_P <- "ACGTACGTAC"; R_P <- "TTGCATTGCA"
dna4 <- function(i) paste0(c("A", "C", "G", "T")[c((i %/% 64L) %% 4L, (i %/% 16L) %% 4L,
                                                   (i %/% 4L) %% 4L, i %% 4L) + 1L],
                           collapse = "")

tmp <- function() {
  d <- file.path(tempdir(), paste0("regioneer-cli-", sample.int(1e6, 1)))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  d
}

write_refs <- function(d, n = 14L) {
  sfx <- vapply(seq_len(n), dna4, character(1))
  ins <- c(paste0("AAAACCCC", sfx), paste0("TTTTGGGG", sfx))
  p <- file.path(d, "refs.tsv")
  data.table::fwrite(data.frame(
    species = rep(c("T", "N1"), each = n),
    isolate_group = c(sprintf("T|S%d", seq_len(n)), sprintf("N1|S%d", seq_len(n))),
    genome = paste0("G", seq_len(2L * n)),
    seq = paste0("AAAAA", F_P, ins, reverse_complement(R_P), "TTTTT"),
    coords = "1-60", strand = "+", copy_id = "c1", provenance_tier = "A", source = "RefSeq",
    retrieval_date = "2026-11-25", sequence_checksum = "x", taxonomy_version = "ncbi-2026-11-24"),
    p, sep = "\t", quote = FALSE)
  p
}

write_panel <- function(d) {
  p <- file.path(d, "panel.yaml")
  writeLines(c("target: T", "neighbours:", "  - N1", "habitat: adult_gut"), p)
  p
}

write_assays <- function(d) {
  p <- file.path(d, "assays.yaml")
  writeLines(c("- name: works", paste0("  forward: ", F_P), paste0("  reverse: ", R_P),
               "  read_layout: SE", "  read_length: 500", "  min_merge_overlap: 0"), p)
  p
}

# ---- the verb set is fixed --------------------------------------------------------------------

test_that("the CLI verb set matches Stage 2.5 and is not renamed", {
  v <- cli_verbs()
  expect_setequal(unique(v$verb),
                  c("references", "panels", "assays", "resolve", "benchmark", "recommend"))
  expect_true(all(c("build", "validate", "suggest", "extract", "run") %in%
                    stats::na.omit(v$subcommand)))
  expect_identical(unit_of(v), "verb")
})

test_that("the plan's --neighbors spelling is kept on the command line", {
  # the R argument is `neighbours`; the plan spells the flag `--neighbors`, and the plan fixes
  # the command-line name
  req <- cli_verbs()$required[cli_verbs()$verb == "recommend"]
  expect_match(req, "neighbors")
  expect_false(grepl("neighbours", req))
})

# ---- parsing ---------------------------------------------------------------------------------

test_that("no arguments or --help gives usage rather than an error", {
  for (a in list(character(0), "--help", "-h", "help")) {
    p <- cli_parse(a)
    expect_true(is.na(p$verb))
  }
  u <- cli_usage()
  expect_true(any(grepl("^Usage:", u)))
  expect_true(any(grepl("not frozen", u)))          # D29 is on the usage screen
  expect_identical(unit_of(u), "verb")
})

test_that("an unknown verb or subcommand is named, with the valid set", {
  expect_error(cli_parse("rank"), "Unknown verb")   # the ranking product is closed
  expect_error(cli_parse(c("panels", "rank")), "Unknown subcommand")
  expect_error(cli_parse("panels"), "needs a subcommand")
  expect_error(cli_parse(c("resolve", "now")), "takes no subcommand")
})

test_that("an unknown flag is an error, never a silence", {
  expect_error(cli_parse(c("benchmark", "run", "--config", "c.yaml", "--seed", "1")),
               "Unknown flag")
  expect_error(cli_parse(c("benchmark", "run", "--config", "c.yaml", "--seed", "1")),
               "turns a typo into a wrong answer")
})

test_that("a flag with no value is not silently treated as TRUE", {
  expect_error(cli_parse(c("benchmark", "run", "--config")), "has no value")
  expect_error(cli_parse(c("benchmark", "run", "--config", "--out", "x")), "has no value")
})

test_that("a repeated flag is an error rather than last-one-wins", {
  expect_error(cli_parse(c("benchmark", "run", "--config", "a", "--config", "b")),
               "given twice")
})

test_that("--flag=value and --flag value both parse", {
  expect_identical(cli_parse(c("benchmark", "run", "--config=a.yaml"))$opts$config, "a.yaml")
  expect_identical(cli_parse(c("benchmark", "run", "--config", "a.yaml"))$opts$config, "a.yaml")
})

test_that("a missing required flag is named", {
  expect_error(cli_parse(c("references", "build")), "--manifest")
  expect_error(cli_parse(c("panels", "validate")), "--panels")
})

test_that("a missing tolerance says there is no default and why", {
  e <- expect_error(cli_parse(c("recommend", "--target", "T", "--neighbors", "n.txt",
                                "--assays", "a.yaml", "--references", "r.tsv")),
                    "--tolerance")
  expect_match(conditionMessage(e), "no default tolerance")
  expect_match(conditionMessage(e), "D28")
})

test_that("every required flag in the table is reachable and no flag is both required and optional", {
  v <- cli_verbs()
  for (i in seq_len(nrow(v))) {
    req <- unlist(strsplit(v$required[i], ",", fixed = TRUE))
    opt <- unlist(strsplit(v$optional[i], ",", fixed = TRUE))
    expect_length(intersect(req[nzchar(req)], opt[nzchar(opt)]), 0L)
  }
})

# ---- dispatch --------------------------------------------------------------------------------

test_that("resolve returns a table with verdicts honestly unassigned", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  res <- cli_main(c("resolve", "--panel", write_panel(d), "--assays", write_assays(d),
                    "--references", write_refs(d)))
  expect_s3_class(res, "resolvability")
  expect_true(all(is.na(res$verdict)))            # resolve() does not assign; abstain() does
  expect_false("reason_class" %in% names(res))
})

test_that("verdicts are all-or-none on analysis-tier, habitat and tolerance", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  base <- c("resolve", "--panel", write_panel(d), "--assays", write_assays(d),
            "--references", write_refs(d))
  expect_error(cli_main(c(base, "--analysis-tier", "deposits_16s")), "all of")
  expect_error(cli_main(c(base, "--analysis-tier", "deposits_16s", "--habitat", "adult_gut")),
               "guessed key is not the rule")
  res <- suppressWarnings(cli_main(c(base, "--analysis-tier", "deposits_16s", "--habitat", "adult_gut",
                                     "--tolerance", "0.01")))
  expect_identical(res$verdict, "resolvable")
  expect_identical(res$reason_class, "deficit_below_tolerance")
})

test_that("--out needs verdicts, and refuses to report an unassigned table", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  base <- c("resolve", "--panel", write_panel(d), "--assays", write_assays(d),
            "--references", write_refs(d))
  expect_error(cli_main(c(base, "--out", file.path(d, "r.json"))), "needs verdicts")
})

test_that("--out derives provenance from the store and requires the rest", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  base <- c("resolve", "--panel", write_panel(d), "--assays", write_assays(d),
            "--references", write_refs(d), "--analysis-tier", "deposits_16s",
            "--habitat", "adult_gut", "--tolerance", "0.01")
  out <- file.path(d, "r.json")
  expect_error(suppressWarnings(cli_main(c(base, "--out", out))), "--frame")
  expect_error(suppressWarnings(cli_main(c(base, "--out", out, "--frame", "gLM-screened"))),
               "--prevalence-version")
  suppressWarnings(suppressMessages(
    cli_main(c(base, "--out", out, "--frame", "gLM-screened",
               "--prevalence-version", "metaphlan-3.20.0"))))
  expect_true(file.exists(out))
  j <- jsonlite::fromJSON(paste(readLines(out), collapse = ""), simplifyVector = FALSE)
  # derived from the store rather than asked for again
  expect_identical(j$provenance$taxonomy_version_reference, "ncbi-2026-11-24")
  expect_identical(j$provenance$reference_source, "RefSeq")
  expect_identical(j$provenance$retrieval_date, "2026-11-25")
  expect_identical(j$provenance$frame, "gLM-screened")
})

test_that("a store carrying two taxonomy versions has no single one to report", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  p <- write_refs(d)
  r <- data.table::fread(p, sep = "\t", colClasses = "character")
  r$taxonomy_version[1] <- "ncbi-2025-01-01"      # D47: never two versions for one organism
  data.table::fwrite(r, p, sep = "\t", quote = FALSE)
  expect_error(suppressWarnings(cli_main(
    c("resolve", "--panel", write_panel(d), "--assays", write_assays(d), "--references", p,
      "--analysis-tier", "deposits_16s", "--habitat", "adult_gut", "--tolerance", "0.01",
      "--out", file.path(d, "r.json"), "--frame", "f", "--prevalence-version", "v"))),
    "2 values for")
})

test_that("a rule row marked not applicable under D43 refuses through the CLI too", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  expect_error(suppressWarnings(cli_main(
    c("resolve", "--panel", write_panel(d), "--assays", write_assays(d),
      "--references", write_refs(d), "--analysis-tier", "complete_genomes", "--habitat", "oral",
      "--tolerance", "0.01"))), "applicable = no")
})

test_that("the one verb that is still a stub names its activity through the CLI", {
  # panels validate left this test when A2.2 implemented panels_validate() on 25 November 2026
  expect_error(cli_main(c("benchmark", "run", "--config", "c.yaml")), "not implemented")
  expect_error(cli_main(c("benchmark", "run", "--config", "c.yaml")), "A2.9")
})

test_that("panels validate reports a missing file rather than a stub message", {
  expect_error(cli_main(c("panels", "validate", "--panels", "nope.tsv")), "not found")
})

# ---- input readers ---------------------------------------------------------------------------

test_that("a panel file without a target or neighbours is refused", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  p <- file.path(d, "bad.yaml")
  writeLines("target: T", p)
  expect_error(cli_main(c("resolve", "--panel", p, "--assays", write_assays(d),
                          "--references", write_refs(d))), "missing key")
  expect_error(cli_main(c("resolve", "--panel", file.path(d, "nope.yaml"),
                          "--assays", write_assays(d), "--references", write_refs(d))),
               "not found")
})

test_that("an assay file missing an oligo is refused, and a single assay need not be a list", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  p <- file.path(d, "a.yaml")
  writeLines(c("name: x", paste0("forward: ", F_P), paste0("reverse: ", R_P),
               "read_layout: SE", "read_length: 500", "min_merge_overlap: 0"), p)
  res <- cli_main(c("resolve", "--panel", write_panel(d), "--assays", p,
                    "--references", write_refs(d)))
  expect_identical(nrow(res), 1L)
  writeLines(c("name: x", paste0("forward: ", F_P)), p)
  expect_error(cli_main(c("resolve", "--panel", write_panel(d), "--assays", p,
                          "--references", write_refs(d))), "missing key")
})

test_that("primers pair into assays on expected_span, not on name", {
  # name cannot be the key: primers_load() refuses a name mapping to two sequences, so a
  # forward and a reverse can never share one. expected_span is the only grouping field.
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  p <- file.path(d, "primers.tsv")
  base <- data.frame(name = c("fwd1", "rev1"), direction = c("F", "R"),
                     sequence = c(F_P, R_P), citation = "doi:x", intended_domain = "bacteria",
                     expected_span = "V4", platform = "illumina")
  data.table::fwrite(base, p, sep = "\t", quote = FALSE)
  obs <- cli_main(c("assays", "extract", "--references", write_refs(d), "--primers", p))
  expect_true(nrow(obs) > 0L)
})

test_that("an unpaired span, or an ambiguous one, is reported rather than resolved", {
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  p <- file.path(d, "primers.tsv")
  one <- data.frame(name = "fwd1", direction = "F", sequence = F_P, citation = "doi:x",
                    intended_domain = "bacteria", expected_span = "V4", platform = "illumina")
  data.table::fwrite(one, p, sep = "\t", quote = FALSE)
  expect_error(cli_main(c("assays", "extract", "--references", write_refs(d), "--primers", p)),
               "0 reverse")
  # two forward variants for one span: a choice between primer variants, not a default
  two <- data.frame(name = c("fwd1", "fwd2", "rev1"), direction = c("F", "F", "R"),
                    sequence = c(F_P, "ACGTACGTAA", R_P), citation = "doi:x",
                    intended_domain = "bacteria", expected_span = "V4", platform = "illumina")
  data.table::fwrite(two, p, sep = "\t", quote = FALSE)
  e <- expect_error(cli_main(c("assays", "extract", "--references", write_refs(d),
                               "--primers", p)), "2 forward")
  expect_match(conditionMessage(e), "not this function's decision")
})

test_that("resolve without --out writes rows to stdout and the summary to stderr", {
  # a command that computes an answer and then says nothing is indistinguishable from one that
  # silently failed; and the rows must be on stdout so `regioneer resolve > rows.tsv` works,
  # because cli writes the human summary to stderr
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  a <- c("resolve", "--panel", write_panel(d), "--assays", write_assays(d),
         "--references", write_refs(d))
  o <- capture.output(invisible(cli_main(a)), type = "output")
  expect_true(any(grepl("^panel\\tassay", o)))        # a TSV header, machine readable
  expect_true(any(grepl("works", o)))
  m <- capture.output(invisible(cli_main(a)), type = "message")
  expect_true(any(grepl("resolvability", m)))        # the human summary, on stderr
})

test_that("redirecting stdout to a file captures the rows, asserted on the file itself", {
  # This is the only form of this test that would have caught the bug. Asserting on the return
  # value passes whichever stream the rows go to; `regioneer resolve > rows.tsv` capturing an
  # empty file is a data-loss bug with no error message, in the most ordinary usage there is.
  # sink() diverts the same stream shell redirection does, and cli's summary does not follow it.
  d <- tmp(); on.exit(unlink(d, recursive = TRUE), add = TRUE)
  f <- file.path(d, "rows.tsv")
  a <- c("resolve", "--panel", write_panel(d), "--assays", write_assays(d),
         "--references", write_refs(d))
  con <- file(f, "w")
  # reset the sink even if the call below fails; a left-open sink swallows the rest of the suite
  on.exit(while (sink.number() > 0L) sink(), add = TRUE, after = FALSE)
  sink(con)
  invisible(cli_main(a))
  sink()
  close(con)

  expect_true(file.exists(f))
  lines <- readLines(f)
  expect_gte(length(lines), 2L)                       # a header and at least one row
  expect_identical(strsplit(lines[1], "\t")[[1]][1:2], c("panel", "assay"))
  expect_true(any(grepl("works", lines)))
  # min_depth is on the redirected row, per Stage 2.3 rule 8
  expect_true("min_depth" %in% strsplit(lines[1], "\t")[[1]])
  # and the human summary did NOT land in the data file
  expect_false(any(grepl("resolvability", lines)))
  expect_false(any(grepl("No verdict has been assigned", lines)))

  # the file parses back as a table, which is the point of putting it on stdout
  back <- utils::read.delim(f, stringsAsFactors = FALSE)
  expect_identical(nrow(back), 1L)
  expect_identical(back$assay, "works")
})
