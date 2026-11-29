# Q29 sweep, panel-level step. The amplification-set comparison (ispcr_scan.R outputs) found
# real differences at mismatch={1,2} - not confined to the six already-known V3-V4 panels, but
# scattered broadly (~600-700 of ~41,000 rows per mismatch level, across all three assays,
# 34-40 distinct species each). That rules out the hoped-for "nothing changes" result, so per
# the project lead's own methodology this step brings the actual panel-level pipeline back for
# the affected region - reusing the raw ispcr() outputs already on disk (no rescanning) as the
# `observations` cache resolve() expects, exactly as the published runner scripts did.
#
# depth (target_depth, neighbour_depth, min_depth) CANNOT be affected by max_mismatch:
# reference_depth() is computed purely from the store's isolate_group structure and never
# touches ispcr output - checked directly in references.R. So the depth-gate branch of
# abstain() is identical at every mismatch level; only n_amplified (is there ANY usable product
# per side) and the ceiling (once both sides have product) can move.
args <- commandArgs(trailingOnly = TRUE)
tier <- args[1]              # "deposits_16s" or "complete_genomes"
scan_prefix <- args[2]       # e.g. results/a3_1/ispcr_scan_dep or results/a3_1/ispcr_scan_cg
out_path <- args[3]

suppressMessages(devtools::load_all("regioneer", quiet = TRUE))

TOL <- 0.01
panels <- data.table::fread("results/a3_1/panels_d53.tsv", sep = "\t", colClasses = "character")
shared <- data.table::fread("results/a3_1/shared_taxa.tsv", sep = "\t", colClasses = "character")
shared_labels <- unique(unlist(strsplit(shared$panel_labels, ";", fixed = TRUE)))

store_path <- if (tier == "deposits_16s") "results/a3_1/deposits_store.tsv.gz" else "results/a3_1/reference_store.tsv.gz"
store_all <- data.table::fread(store_path, sep = "\t", na.strings = NULL, colClasses = "character")
have <- unique(store_all$species)

HAB <- c(adult_gut = "adult_gut", infant_gut = "infant_gut", oral = "oral",
         skin = "skin", vaginal_PROVISIONAL = "vaginal")
ids <- unique(panels$panel_id)

oligos <- oligos_load("regioneer/inst/extdata/oligos.tsv")
atab   <- assay_table_load("regioneer/inst/extdata/assays.tsv", oligos = oligos)
AS     <- assays_from_tables(oligos, atab)
ASSAY_NAMES <- vapply(AS, function(a) a$name, character(1))

load_cache <- function(mm) {
  # MUST produce real <observation> objects, not plain data.tables - a bare fread()+split()
  # looked fine until the first panel that actually reaches collisions_build() with it, which
  # is exactly the failure mode this project already documented once (ispcr.R's own comments
  # on rbindlist stripping the class). observation() keeps only its five required columns, so
  # the extra ones (species, insert_length, amplicon_length, n_products) are re-attached after,
  # mirroring ispcr()'s own pattern exactly.
  f <- sprintf("%s_mm%d.tsv", scan_prefix, mm)
  d <- data.table::fread(f, sep = "\t", na.strings = NULL, colClasses = "character")
  d[, insert_length := suppressWarnings(as.integer(insert_length))]
  d[, amplicon_length := suppressWarnings(as.integer(amplicon_length))]
  d[, n_products := suppressWarnings(as.integer(n_products))]
  d[nzchar(failure_code) == FALSE, failure_code := NA_character_]
  d[nzchar(insert) == FALSE, insert := NA_character_]
  lapply(split(d, d$assay), function(part) {
    obs <- observation(part)
    extra <- setdiff(names(part), names(obs))
    for (e in extra) obs[[e]] <- part[[e]]
    obs
  })
}

rule <- refusal_rule()

verdict_table <- function(mm) {
  cache <- load_cache(mm)
  rows <- vector("list", length(ids))
  for (i in seq_along(ids)) {
    id <- ids[i]
    sub <- panels[panel_id == id]
    hab_file <- sub$habitat[1]
    hab <- unname(HAB[hab_file])
    members <- unique(sub$species)
    absent <- setdiff(members, have)
    if (length(absent)) {
      rows[[i]] <- data.table::data.table(panel_id = id, assay = ASSAY_NAMES,
                                          stage = "panels_validate", verdict = NA_character_,
                                          ceiling = NA_real_)
      next
    }
    st <- reference_store(store_all[species %in% members])
    pnl <- panel(sub$species[sub$role == "target"][1], sub$species[sub$role == "neighbour"],
                 habitat = hab, neighbour_source = "habitat_suggested")
    res <- try(resolve(pnl, AS, st, observations = cache), silent = TRUE)
    if (inherits(res, "try-error")) {
      cat(sprintf("RESOLVE ERROR panel=%s mm=%d: %s\n", id, mm,
                  trimws(conditionMessage(attr(res, "condition")))))
      rows[[i]] <- data.table::data.table(panel_id = id, assay = ASSAY_NAMES,
                                          stage = "resolve", verdict = NA_character_,
                                          ceiling = NA_real_)
      next
    }
    applicable <- rule$applicable[rule$analysis_tier == tier & rule$habitat == hab]
    if (identical(applicable, "yes")) {
      ab <- suppressWarnings(abstain(res, tier, hab, tolerance = TOL,
                                     shared_reference_taxon = any(members %in% shared_labels)))
      rows[[i]] <- data.table::data.table(panel_id = id, assay = res$assay, stage = "abstain",
                                          verdict = ab$verdict, ceiling = res$ceiling)
    } else {
      rows[[i]] <- data.table::data.table(panel_id = id, assay = res$assay, stage = "resolve_only",
                                          verdict = NA_character_, ceiling = res$ceiling)
    }
  }
  data.table::rbindlist(rows)
}

cat("tier:", tier, "\n")
t0 <- Sys.time()
v0 <- verdict_table(0L); cat("mm=0 done,", round(as.numeric(difftime(Sys.time(), t0, units="secs"))), "s\n")
v1 <- verdict_table(1L); cat("mm=1 done\n")
v2 <- verdict_table(2L); cat("mm=2 done\n")

key <- c("panel_id", "assay")
m <- merge(v0, v1, by = key, suffixes = c("_mm0", "_mm1"))
m <- merge(m, v2, by = key)
data.table::setnames(m, c("stage", "verdict", "ceiling"), c("stage_mm2", "verdict_mm2", "ceiling_mm2"))

diff01 <- m[verdict_mm0 != verdict_mm1 | (is.na(verdict_mm0) != is.na(verdict_mm1))]
diff02 <- m[verdict_mm0 != verdict_mm2 | (is.na(verdict_mm0) != is.na(verdict_mm2))]
cat(sprintf("panel-assay rows with verdict changed at mm1: %d\n", nrow(diff01)))
cat(sprintf("panel-assay rows with verdict changed at mm2: %d\n", nrow(diff02)))

data.table::fwrite(m, out_path, sep = "\t")
cat("wrote", out_path, "\n")
if (nrow(diff01) || nrow(diff02)) {
  cat("\n=== CHANGED VERDICTS ===\n")
  print(unique(rbind(diff01, diff02, fill = TRUE))[, .(panel_id, assay, verdict_mm0, verdict_mm1, verdict_mm2,
                                                        ceiling_mm0, ceiling_mm1, ceiling_mm2)])
}
