# Q29 sweep, position-tagged. Resumable per label, mirroring extract_deposits.py's and
# fix_orientation.py's own established pattern exactly: one small output file per label,
# skipped on restart if already present, so a kill costs whatever labels were mid-flight, not
# the whole run. Added after three sessions in a row where a long-running single-shot version
# of this script was killed (always all jobs at once - diagnosed as the parent session or
# machine sleep, not this code), each time losing 3+ hours with nothing to show for it.
#
# Position tracking (forward_mismatch_positions, reverse_mismatch_positions) makes the
# mismatch=2 run of this script a superset of every other grid cell: mismatch=0 and mismatch=1
# are a row filter on it, and every terminal-window variant is a filter on the recorded
# positions - not a separate scan. Validated against data already on disk before relying on
# it: amplified-row sets nest monotonically across mismatch=0/1/2 on the deposits tier (zero
# violations except the one already-identified multiple_products case), and no row that stays
# amplified ever changes its reported insert - ruling out a seed-length or early-termination
# shortcut in the scanner as a function of max_mismatch.
args <- commandArgs(trailingOnly = TRUE)
store_path <- args[1]
max_mismatch <- as.integer(args[2])
out_path <- args[3]

suppressMessages(devtools::load_all("regioneer", quiet = TRUE))

store_all <- data.table::fread(store_path, sep = "\t", na.strings = NULL, colClasses = "character")
oligos <- oligos_load("regioneer/inst/extdata/oligos.tsv")
atab   <- assay_table_load("regioneer/inst/extdata/assays.tsv", oligos = oligos)
AS     <- assays_from_tables(oligos, atab)

# RESTRICTED TO THE SAME SCOPE THE PUBLISHED RUNS ACTUALLY USED - see prior version's note.
have <- unique(store_all$species)
panels <- data.table::fread("results/a3_1/panels_d53.tsv", sep = "\t", colClasses = "character")
runnable_labels <- sort(unique(unlist(lapply(split(panels$species, panels$panel_id), function(m) {
  if (all(unique(m) %in% have)) unique(m) else character(0)
}))))
cat(sprintf("store=%s  max_mismatch=%d  %d labels  n_assays=%d\n",
            store_path, max_mismatch, length(runnable_labels), length(AS)))

chunk_dir <- paste0(out_path, ".chunks")
dir.create(chunk_dir, showWarnings = FALSE, recursive = TRUE)
safe_name <- function(lab) gsub("[^A-Za-z0-9]+", "_", lab)

already <- list.files(chunk_dir, pattern = "\\.tsv$")
cat(sprintf("%d of %d labels already done (resumed)\n", length(already), length(runnable_labels)))

t0 <- Sys.time()
for (i in seq_along(runnable_labels)) {
  lab <- runnable_labels[i]
  chunk_file <- file.path(chunk_dir, paste0(safe_name(lab), ".tsv"))
  if (file.exists(chunk_file)) next
  sub_store <- reference_store(store_all[species == lab])
  obs <- assays_extract(sub_store, AS, max_mismatch = max_mismatch, three_prime = NULL)
  out <- data.table::as.data.table(obs)[, c("genome", "copy_id", "assay", "species",
                                             "failure_code", "insert", "insert_length",
                                             "amplicon_length", "n_products",
                                             "forward_mismatch_positions",
                                             "reverse_mismatch_positions"), with = FALSE]
  # write to a temp name then rename, so a kill mid-write never leaves a chunk that LOOKS done
  tmp <- paste0(chunk_file, ".tmp")
  data.table::fwrite(out, tmp, sep = "\t")
  file.rename(tmp, chunk_file)
  if (i %% 10 == 0 || i == length(runnable_labels)) {
    cat(sprintf("  [%d/%d] %s  %.1f min elapsed\n", i, length(runnable_labels), lab,
                as.numeric(difftime(Sys.time(), t0, units = "mins"))))
    utils::flush.console()
  }
}

all_chunks <- list.files(chunk_dir, pattern = "\\.tsv$", full.names = TRUE)
if (length(all_chunks) != length(runnable_labels)) {
  cli::cli_abort("{length(all_chunks)} chunk files present, expected {length(runnable_labels)}.")
}
merged <- data.table::rbindlist(lapply(all_chunks, data.table::fread, sep = "\t",
                                       na.strings = NULL, colClasses = "character"))
data.table::fwrite(merged, out_path, sep = "\t")
cat(sprintf("wrote %s: %d rows merged from %d label chunks\n", out_path, nrow(merged), length(all_chunks)))
