# Q29 full grid, computed as validated filters over the mm=2 position-tagged superset scan -
# NOT inferred from endpoint agreement. The project lead's point stands even here: the ceiling
# is not monotone in the amplification set, so "verdict same at mm=0 and unwindowed mm=k" does
# not prove "verdict same under a window at mm=k" - that would be the same shortcut in a new
# guise. Every cell below is independently run through the real resolve()/abstain() pipeline.
#
# The filter itself (derive_row, below) was validated before being trusted anywhere: applied to
# the deposits mm=2 superset at max_mismatch={0,1}, three_prime=NULL, it reproduced the real,
# independently-scanned ispcr_scan_dep_mm0.tsv / mm1.tsv row for row - 0 of 41,130 rows differed
# (see the Python check this script's log references). Three rows (multiple_products at mm=2,
# all in deposits) cannot be filtered and were resolved directly via ispcr_one(): all three are
# a clean single product at mm=0/1 under every window and multiple_products at mm=2 under every
# window, hardcoded below rather than re-derived each time.
suppressMessages(devtools::load_all("regioneer", quiet = TRUE))

TOL <- 0.01
panels <- data.table::fread("results/a3_1/panels_d53.tsv", sep = "\t", colClasses = "character")
shared <- data.table::fread("results/a3_1/shared_taxa.tsv", sep = "\t", colClasses = "character")
shared_labels <- unique(unlist(strsplit(shared$panel_labels, ";", fixed = TRUE)))
HAB <- c(adult_gut = "adult_gut", infant_gut = "infant_gut", oral = "oral",
         skin = "skin", vaginal_PROVISIONAL = "vaginal")
ids <- unique(panels$panel_id)
oligos <- oligos_load("regioneer/inst/extdata/oligos.tsv")
atab   <- assay_table_load("regioneer/inst/extdata/assays.tsv", oligos = oligos)
AS     <- assays_from_tables(oligos, atab)
ASSAY_NAMES <- vapply(AS, function(a) a$name, character(1))
PRIMER_LEN <- list(
  "V3-V4_Herlemann2011" = c(fl = 17L, rl = 21L),
  "V4_515F-806R_Caporaso2012" = c(fl = 19L, rl = 20L),
  "V4_515F-806RB_Caporaso2012-Apprill2015" = c(fl = 19L, rl = 20L)
)
SPECIAL <- list(
  "PQ845695.1|PQ845695.1|V3-V4_Herlemann2011",
  "MK491115.1|MK491115.1|V4_515F-806R_Caporaso2012",
  "MK491115.1|MK491115.1|V4_515F-806RB_Caporaso2012-Apprill2015"
)
rule <- refusal_rule()

parse_pos <- function(s) if (!nzchar(s)) integer(0) else as.integer(strsplit(s, ";", fixed = TRUE)[[1]])

# Builds the derived (failure_code, insert) columns for one (max_mismatch, n_terminal-or-NULL)
# setting, from the mm=2 superset table `d` (a data.table already carrying the parsed position
# lists in list-columns `fmm`/`rmm`).
derive_cols <- function(d, max_mismatch, n_terminal = NULL) {
  key <- paste(d$genome, d$copy_id, d$assay, sep = "|")
  is_special <- key %in% SPECIAL
  fl <- vapply(d$assay, function(a) PRIMER_LEN[[a]]["fl"], integer(1))
  rl <- vapply(d$assay, function(a) PRIMER_LEN[[a]]["rl"], integer(1))
  out_code <- d$failure_code
  out_insert <- d$insert
  for (i in which(!is_special)) {
    code <- d$failure_code[i]
    if (!is.na(code) && code == "no_product") next                 # stays no_product
    # 'amplified' (NA) or 'insert_not_covered': a clean single product at mm=2
    fmm <- d$fmm[[i]]; rmm <- d$rmm[[i]]
    accept <- length(fmm) <= max_mismatch && length(rmm) <= max_mismatch
    if (accept && !is.null(n_terminal)) {
      if (any(fmm > fl[i] - n_terminal) || any(rmm > rl[i] - n_terminal)) accept <- FALSE
    }
    if (!accept) { out_code[i] <- "no_product"; out_insert[i] <- NA_character_ }
  }
  # the three special rows: hardcoded from direct ispcr_one() verification (this script's header)
  out_code[is_special] <- ifelse(max_mismatch >= 2, "multiple_products", NA_character_)
  out_insert[is_special][max_mismatch >= 2] <- NA_character_
  list(failure_code = out_code, insert = out_insert)
}

load_superset <- function(path) {
  d <- data.table::fread(path, sep = "\t", na.strings = NULL, colClasses = "character")
  d[nzchar(failure_code) == FALSE, failure_code := NA_character_]
  d[nzchar(insert) == FALSE, insert := NA_character_]
  d[, insert_length := suppressWarnings(as.integer(insert_length))]
  d[, amplicon_length := suppressWarnings(as.integer(amplicon_length))]
  d[, n_products := suppressWarnings(as.integer(n_products))]
  d[, fmm := lapply(forward_mismatch_positions, parse_pos)]
  d[, rmm := lapply(reverse_mismatch_positions, parse_pos)]
  d
}

to_cache <- function(d, failure_code, insert) {
  d2 <- data.table::copy(d)
  d2[, failure_code := failure_code]
  d2[, insert := insert]
  d2[nchar(insert) == 0 | is.na(insert), insert_length := NA_integer_]
  lapply(split(d2, d2$assay), function(part) {
    obs <- observation(part)
    extra <- setdiff(names(part), names(obs))
    for (e in extra) obs[[e]] <- part[[e]]
    obs
  })
}

verdict_table <- function(tier, store_all, have, cache) {
  rows <- vector("list", length(ids))
  for (i in seq_along(ids)) {
    id <- ids[i]
    sub <- panels[panel_id == id]
    hab_file <- sub$habitat[1]; hab <- unname(HAB[hab_file])
    members <- unique(sub$species); absent <- setdiff(members, have)
    if (length(absent)) {
      rows[[i]] <- data.table::data.table(panel_id = id, assay = ASSAY_NAMES, verdict = NA_character_, ceiling = NA_real_)
      next
    }
    st <- reference_store(store_all[species %in% members])
    pnl <- panel(sub$species[sub$role == "target"][1], sub$species[sub$role == "neighbour"],
                 habitat = hab, neighbour_source = "habitat_suggested")
    res <- try(resolve(pnl, AS, st, observations = cache), silent = TRUE)
    if (inherits(res, "try-error")) {
      cat(sprintf("RESOLVE ERROR panel=%s: %s\n", id, trimws(conditionMessage(attr(res, "condition")))))
      rows[[i]] <- data.table::data.table(panel_id = id, assay = ASSAY_NAMES, verdict = NA_character_, ceiling = NA_real_)
      next
    }
    applicable <- rule$applicable[rule$analysis_tier == tier & rule$habitat == hab]
    if (identical(applicable, "yes")) {
      ab <- suppressWarnings(abstain(res, tier, hab, tolerance = TOL,
                                     shared_reference_taxon = any(members %in% shared_labels)))
      rows[[i]] <- data.table::data.table(panel_id = id, assay = res$assay, verdict = ab$verdict, ceiling = res$ceiling)
    } else {
      rows[[i]] <- data.table::data.table(panel_id = id, assay = res$assay, verdict = NA_character_, ceiling = res$ceiling)
    }
  }
  data.table::rbindlist(rows)
}

run_tier <- function(tier, store_path, superset_path) {
  cat("\n################ TIER:", tier, "################\n")
  store_all <- data.table::fread(store_path, sep = "\t", na.strings = NULL, colClasses = "character")
  have <- unique(store_all$species)
  d <- load_superset(superset_path)

  baseline <- verdict_table(tier, store_all, have, to_cache(d, derive_cols(d, 0, NULL)$failure_code, derive_cols(d, 0, NULL)$insert))
  data.table::setnames(baseline, c("verdict", "ceiling"), c("verdict_base", "ceiling_base"))

  grid <- list(mm1_w5 = list(1, 5), mm1_w3 = list(1, 3), mm2_w5 = list(2, 5), mm2_w3 = list(2, 3),
               mm1_none = list(1, NULL), mm2_none = list(2, NULL))
  any_change <- FALSE
  for (nm in names(grid)) {
    mm <- grid[[nm]][[1]]; w <- grid[[nm]][[2]]
    dc <- derive_cols(d, mm, w)
    vt <- verdict_table(tier, store_all, have, to_cache(d, dc$failure_code, dc$insert))
    m <- merge(baseline, vt, by = c("panel_id", "assay"))
    diff <- m[verdict_base != verdict | (is.na(verdict_base) != is.na(verdict))]
    cat(sprintf("%-10s (mismatch=%d, window=%s): %d of %d panel-assay rows differ from mm=0 baseline\n",
                nm, mm, if (is.null(w)) "none" else w, nrow(diff), nrow(m)))
    if (nrow(diff)) {
      any_change <- TRUE
      print(diff[, .(panel_id, assay, verdict_base, verdict, ceiling_base, ceiling)])
    }
  }
  if (!any_change) cat(sprintf("TIER %s: ZERO verdict changes across the entire grid, every cell independently computed.\n", tier))
}

run_tier("deposits_16s", "results/a3_1/deposits_store.tsv.gz", "results/a3_1/ispcr_scan_dep_mm2_pos.tsv")
run_tier("complete_genomes", "results/a3_1/reference_store.tsv.gz", "results/a3_1/ispcr_scan_cg_mm2_pos.tsv")
