# The five-habitat run, on the single verified assay V3-V4 (Herlemann 2011 oligos).
#
# What one assay costs is narrower than it looks. The habitat coverage verdicts, the 25-fold
# depth variation, oral's refusal and the non-transport argument all turn on reference depth and
# panel composition rather than on which assay is run. What a second assay would add is the
# demonstration that the preferred assay varies across panels - a claim already carried by Stage
# 1 and by the contradicting literature.
#
# D43 marks the complete-genome tier UNAVAILABLE in adult gut and oral (rows R06 and R08,
# applicable = no). A3.1 built only that tier, so those two habitats can have a measured ceiling
# and CANNOT have a verdict. That is reported, not worked around: abstain() refuses, and the
# reason is recorded per panel.
#
# Two defects of the first attempt are fixed here, both found when the run was stopped at panel
# 50 of 265 after 41 minutes and had written NOTHING.
#
#   1. It wrote only at the end, so being stopped lost all of it. Every panel's row is now
#      appended as it completes, so a stop costs the current panel and nothing else.
#   2. It re-scanned overlapping panels. ispcr() is row-wise and panel-independent, so the five
#      skin Staphylococcus panels - identical member sets - each rescanned the same 14,192
#      sequences. Measured over the 104 fully-referenced panels: 128,187 sequence-scans done
#      per-panel against 22,321 done once per label, a factor of 5.7. The cache is built once
#      with ispcr_cache() and resolve() restricts it per panel; test-resolve.R asserts the
#      cached and uncached tables are identical, so this buys speed and not different numbers.
suppressMessages(devtools::load_all("regioneer", quiet = TRUE))

TOL <- 0.01                                   # D28
store_all <- data.table::fread("results/a3_1/reference_store.tsv.gz", sep = "\t",
                               na.strings = NULL, colClasses = "character")
have <- unique(store_all$species)
panels <- data.table::fread("results/a3_1/panels_d53.tsv", sep = "\t", colClasses = "character")
shared <- data.table::fread("results/a3_1/shared_taxa.tsv", sep = "\t", colClasses = "character")
shared_labels <- unique(unlist(strsplit(shared$panel_labels, ";", fixed = TRUE)))

oligos <- oligos_load("regioneer/inst/extdata/oligos.tsv")
atab   <- assay_table_load("regioneer/inst/extdata/assays.tsv", oligos = oligos)
AS     <- assays_from_tables(oligos, atab)
ASSAY_NAMES <- vapply(AS, function(a) a$name, character(1))
for (a in AS) cat("assay:", a$name, "|", a$forward, "/", a$reverse, "\n")

# habitat label in habitat_panels/ -> habitat key in the refusal rule table
HAB <- c(adult_gut = "adult_gut", infant_gut = "infant_gut", oral = "oral",
         skin = "skin", vaginal_PROVISIONAL = "vaginal")

ids <- unique(panels$panel_id)
cat("panels:", length(ids), "\n")

# the cache, over only the labels the runnable panels need
runnable_labels <- sort(unique(unlist(lapply(split(panels$species, panels$panel_id), function(m) {
  if (all(unique(m) %in% have)) unique(m) else character(0)
}))))
cat("fully-referenced panels need", length(runnable_labels), "labels;",
    sum(store_all$species %in% runnable_labels), "store rows\n")
# THE CACHE IS BUILT PER LABEL, NOT OVER THE WHOLE STORE, and the reason is a conflict rather
# than a preference. reference_store() requires (genome, copy_id) to be unique, but D65 emits a
# shared taxid's sequences under BOTH labels, so the same physical copy appears twice with the
# same accession and locus_tag. Measured: 90 duplicated pairs over 180 rows, all four of them
# shared-taxid labels, while (species, genome, copy_id) is unique everywhere and the key is
# unique WITHIN every label. Building per label therefore satisfies the declared contract exactly
# and still removes the 5.7x cross-panel redundancy. Raised as Q27a/Q28; not worked around.
cache <- NULL
if (length(runnable_labels)) {
  tc <- Sys.time()
  per <- lapply(runnable_labels, function(lab)
    ispcr_cache(reference_store(store_all[species == lab]), AS))
  nm <- vapply(AS, function(a) a$name, character(1))
  # rbindlist() strips the observation class, invisibly, until a panel with REAL amplification
  # on both sides reaches collisions_build(), which requires one. Measured on the first run of
  # this script: every panel with actual product failed with "Not an <observation>." and only
  # the degenerate zero-amplification panels survived, because they short-circuit before that
  # check - so the failure mode looked like a handful of ordinary refusals, not a pipeline break.
  # observation_rbind() preserves the class AND every extra column (ispcr()'s own pattern);
  # plain observation() would have dropped `species` and reproduced the same bug differently.
  cache <- lapply(nm, function(a) observation_rbind(lapply(per, function(x) x[[a]])))
  names(cache) <- nm
  cat("ispcr_cache built per label in",
      round(as.numeric(difftime(Sys.time(), tc, units = "mins")), 1), "min;",
      nrow(cache[[1]]), "observations\n")
  utils::flush.console()
}

# D65's six panels contain both labels of a shared taxid. Until Q28 was resolved (26 November
# 2026), reference_store()'s uniqueness key was (genome, copy_id), which these six panels
# legitimately violate (the same physical copy under two labels), so the panel was refused
# before the engine ever saw it and D65's intended not_resolvable-with-a-taxonomic-reason was
# unreachable. The key is now (species, genome, copy_id) - widened to include the label - so
# these six panels flow through the SAME path as every other panel below: they reach resolve(),
# shared_reference_taxon correctly flags them via shared_labels, and abstain()'s own
# reference_taxon_shared branch (already implemented) returns not_resolvable with a real,
# computed ceiling rather than an NA placeholder. No special-casing remains for them here.

OUTF <- "results/a3_1/five_habitat_run.tsv"
if (file.exists(OUTF)) file.remove(OUTF)
emit <- function(df) {
  data.table::fwrite(df, OUTF, sep = "\t", append = file.exists(OUTF),
                     col.names = !file.exists(OUTF))
}
out <- vector("list", length(ids))
t0 <- Sys.time()

# THE CHECKS BELOW ARE A FIXED PRECEDENCE, NOT INDEPENDENT CATEGORIES. Each panel is reported
# under the FIRST check it fails: (1) a member with no reference sequence, (2) resolve() itself
# erroring, (3) the tier inapplicable in this habitat, (4) the depth gate and deficit comparison
# inside abstain(). A panel reported under an early check was never tested against a later one.
#
# D65's six shared-taxon panels used to be a fifth, FIRST check here ("D65 CONFLICT"), because
# reference_store()'s old uniqueness key rejected them before resolve() ever ran. Q28 widened
# that key (26 November 2026) specifically so these six panels no longer need special-casing:
# they now fall through to the same resolve()/abstain() path as every other panel, and
# shared_reference_taxon correctly routes them to abstain()'s reference_taxon_shared branch with
# a real computed ceiling, which is what D65 always meant to produce. Checked directly before
# removing the branch: computed from the store, bypassing resolve(), all three adult_gut cases
# fail the depth gate anyway (moot regardless, since D43 bars a verdict there on tier grounds),
# while all three skin cases clear the depth gate and previously had no verdict for no other
# reason - those three are the ones this fix actually changes.
for (i in seq_along(ids)) {
  id <- ids[i]
  sub <- panels[panel_id == id]
  hab_file <- sub$habitat[1]
  hab <- unname(HAB[hab_file])
  members <- unique(sub$species)
  absent <- setdiff(members, have)
  base <- data.frame(panel_id = id, habitat = hab_file, rule_habitat = hab,
                     target = sub$species[sub$role == "target"][1],
                     n_members = length(members), n_without_reference = length(absent),
                     stringsAsFactors = FALSE)

  # EVERY OUTPUT ROW IS ONE (panel, assay) PAIR, with no exception - including the two
  # remaining early-exit refusals below, whose reason has nothing to do with assay choice.
  # Collapsing those to one row per panel while the resolve()-success branch emits one row per
  # assay would mix two units in the same table (Q31 follow-on: resolve()/abstain() already
  # return one row per assay; this script used to silently keep only row [1], which is what made
  # a 3-assay table identical to a 1-assay one before this fix). base[rep(1, n), ] repeats the
  # panel-level columns; only `assay` varies across the n_assays rows these branches produce.
  n_assays <- length(ASSAY_NAMES)

  if (length(absent)) {
    out[[i]] <- cbind(base[rep(1, n_assays), ], data.frame(
      assay = ASSAY_NAMES, runnable = FALSE, stage = "panels_validate",
      ceiling = NA_real_, min_depth = NA_integer_, target_depth = NA_integer_,
      neighbour_depth = NA_integer_, n_observations = NA_integer_, n_amplified = NA_integer_,
      verdict = NA_character_, reason_class = NA_character_,
      note = paste0(length(absent), " member(s) have no reference sequence: ",
                    paste(utils::head(absent, 3), collapse = "; "),
                    ". Applies regardless of assay: no reference sequence exists to run any ",
                    "assay against."),
      stringsAsFactors = FALSE))
    emit(out[[i]])
    next
  }

  st <- reference_store(store_all[species %in% members])
  pnl <- panel(sub$species[sub$role == "target"][1], sub$species[sub$role == "neighbour"],
               habitat = hab, neighbour_source = "habitat_suggested")
  res <- try(resolve(pnl, AS, st, observations = cache), silent = TRUE)
  if (inherits(res, "try-error")) {
    out[[i]] <- cbind(base[rep(1, n_assays), ], data.frame(
      assay = ASSAY_NAMES, runnable = FALSE, stage = "resolve", ceiling = NA_real_,
      min_depth = NA_integer_, target_depth = NA_integer_, neighbour_depth = NA_integer_,
      n_observations = NA_integer_, n_amplified = NA_integer_, verdict = NA_character_,
      reason_class = NA_character_,
      note = paste("resolve() failed for all assays jointly:",
                   trimws(conditionMessage(attr(res, "condition")))),
      stringsAsFactors = FALSE))
    emit(out[[i]])
    next
  }

  # res has one row per assay (resolve()'s own documented contract). abstain() is called ONCE
  # on the whole multi-row table - it is already row-wise internally and returns res with
  # verdict columns attached, one row in and one row out, never collapsing across assays.
  rule <- refusal_rule()
  applicable <- rule$applicable[rule$analysis_tier == "complete_genomes" & rule$habitat == hab]
  if (identical(applicable, "yes")) {
    ab <- suppressWarnings(abstain(res, "complete_genomes", hab, tolerance = TOL,
                                   shared_reference_taxon =
                                     any(members %in% shared_labels)))
    verdict <- ab$verdict; rclass <- ab$reason_class; note <- ab$reason
    stage <- rep("abstain", nrow(res))
  } else {
    verdict <- rep(NA_character_, nrow(res)); rclass <- rep(NA_character_, nrow(res))
    note <- rep(paste0("no verdict: D43 marks the complete_genomes tier applicable = no in ",
                       hab, ", and A3.1 built only that tier. The ceiling is a measurement; ",
                       "the verdict is unavailable, not withheld."), nrow(res))
    stage <- rep("resolve_only", nrow(res))
  }

  out[[i]] <- cbind(base[rep(1, nrow(res)), ], data.frame(
    assay = res$assay, runnable = TRUE, stage = stage,
    ceiling = res$ceiling, min_depth = res$min_depth,
    target_depth = res$target_depth, neighbour_depth = res$neighbour_depth,
    n_observations = res$n_observations, n_amplified = res$n_amplified,
    verdict = verdict, reason_class = rclass, note = note, stringsAsFactors = FALSE))
  emit(out[[i]])

  if (i %% 10 == 0 || i == length(ids)) {
    cat(sprintf("  %3d/%d  %5.1f min elapsed\n", i, length(ids),
                as.numeric(difftime(Sys.time(), t0, units = "mins"))))
    utils::flush.console()
  }
}

res_all <- do.call(rbind, out)
cat("\nwrote", OUTF, "incrementally;", nrow(res_all), "rows\n")

# ---- the zero-versus-missing check applied to RUNS rather than to counts ---------------------
# A run that silently drops or misreports a fraction of its panels is the same defect as a count
# that cannot distinguish a measured zero from a failed query, one level up. The first run of
# this script hit it directly: 95 of 101 runnable panels failed with "Not an <observation>." and
# were recorded as generic errors, 6 degenerate zero-amplification panels "succeeded", and the
# bug was caught only by reading stage-by-stage rather than by this script's own summary, which
# printed two clean-looking tables over a 94% failure rate without remarking on it. This refuses
# to repeat that: the summary below is never printed when an unexplained error exists.
# n_attempted is now panel x assay rows, not panels - every branch above emits one row per
# assay, so this is a clean, uniform unit throughout (no row mixes panel-level and
# panel-assay-level meaning). n_panels is reported alongside it so neither is mistaken for the
# other.
#
# ASSERT THE SHAPE, NOT JUST THE ABSENCE OF ERRORS. The multi-assay fix in this script replaced
# an EARLIER defect of the exact same shape as the rbindlist class-stripping bug documented in
# ispcr.R: both silently discarded data in the runner rather than erroring, and both are
# invisible to a row-count check alone, because a 3-assay run that silently keeps only one
# assay's row still has exactly n_panels rows - row count looks correct while provenance is
# wrong. The fix is checked here explicitly, with the multiplier read from the assay table
# rather than hard-coded, so a future assay added to assays.tsv is covered without editing this
# script, and so a REGRESSION of the same shape stops the run instead of printing a clean-looking
# table over silently-dropped assays.
n_panels <- length(ids)
expected_rows <- n_panels * length(ASSAY_NAMES)
if (nrow(res_all) != expected_rows) {
  cli::cli_abort(c(
    "{.strong Row-shape check failed}: expected {expected_rows} rows ({n_panels} panels x \\
     {length(ASSAY_NAMES)} assays), got {nrow(res_all)}.",
    "i" = "Every branch of the per-panel loop must emit exactly one row per assay. A row count \\
           that still equals n_panels alone is the exact failure this check exists to catch."))
}
if (!setequal(unique(res_all$assay), ASSAY_NAMES) ||
    !all(table(res_all$panel_id) == length(ASSAY_NAMES))) {
  cli::cli_abort("Row-shape check failed: not every panel carries exactly one row per assay.")
}
cat(sprintf("\nrow-shape check passed: %d panels x %d assays = %d rows, verified.\n",
            n_panels, length(ASSAY_NAMES), nrow(res_all)))

n_attempted <- nrow(res_all)
n_errored   <- sum(res_all$stage == "resolve", na.rm = TRUE)      # a try-error: a code failure
n_refused   <- sum(res_all$stage == "panels_validate", na.rm = TRUE)
n_resolved  <- sum(res_all$stage %in% c("resolve_only", "abstain"), na.rm = TRUE)
cat(sprintf(
  "\nn_panels=%d  n_assays=%d  n_attempted(panel-assay rows)=%d  n_resolved=%d  n_refused_with_reason=%d  n_errored=%d\n",
  n_panels, length(ASSAY_NAMES), n_attempted, n_resolved, n_refused, n_errored))

if (n_errored > 0) {
  cat("\n*** REFUSING TO PRINT A VERDICT SUMMARY ***\n")
  cat(sprintf(
    "%d of %d panel-assay rows (%.1f%%) failed with an unexplained error rather than a refusal that names its\n",
    n_errored, n_attempted, 100 * n_errored / n_attempted))
  cat("reason. A summary built from the survivors alone would look clean while describing only\n")
  cat("the rows that happened not to hit the error - the exact failure mode this guard exists\n")
  cat("to stop. Inspect the 'resolve'-stage rows and their notes before trusting anything below.\n\n")
  print(utils::head(res_all[res_all$stage == "resolve", c("habitat", "target", "assay", "note")], 10))
} else {
  cat("\nNo unexplained errors. Every row is resolved or refused with a stated reason.\n\n")
  print(table(res_all$habitat, res_all$runnable, dnn = c("habitat", "runnable")))
  cat("\nverdicts where the tier is applicable, pooled across assays:\n")
  print(table(res_all$habitat, res_all$verdict, useNA = "ifany", dnn = c("habitat", "verdict")))
  cat("\nTHE ASSAY-CHOICE-VARIES COMPARISON - the same panels, by assay:\n")
  print(table(res_all$assay, res_all$verdict, useNA = "ifany", dnn = c("assay", "verdict")))
  cat("\nby habitat and assay:\n")
  print(table(res_all$habitat, res_all$assay, res_all$verdict, useNA = "ifany",
             dnn = c("habitat", "assay", "verdict")))
}
