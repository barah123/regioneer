# A2.8 end-to-end smoke run on real data: the streptomyces panel, with 16S copies collected by
# A1.7 from complete RefSeq genomes. Development use only - these are gLM blocks, which D17
# bars from Regioneer's evaluation set.
suppressPackageStartupMessages({library(data.table); library(jsonlite)})
devtools::load_all("regioneer", quiet = TRUE)

cp <- fread("results/genome_16s_copies.csv")
target <- "Streptomyces griseus"
neigh <- c("Streptomyces albus", "Streptomyces coelicolor",
           "Streptomyces lividans", "Streptomyces venezuelae")
cp <- cp[species %in% c(target, neigh)]

# the copy table holds a hash, so pull the sequences back from the per-species JSON
seqs <- rbindlist(lapply(unique(cp$species), function(sp) {
  f <- file.path("results/a1_7", paste0("copies_", gsub(" ", "_", sp), ".json"))
  d <- fromJSON(f, simplifyVector = FALSE)
  rbindlist(lapply(d$assemblies, function(a) {
    if (!length(a$copies)) return(NULL)
    data.table(species = sp, genome = a$accession,
               copy_id = paste0("c", seq_along(a$copies)),
               seq = vapply(a$copies, function(x) x$seq, character(1)),
               biosample = if (is.null(a$biosample)) "" else a$biosample)
  }))
}))
seqs[, isolate_group := paste0(species, "|", ifelse(nzchar(biosample), biosample, genome))]
store <- reference_store(seqs[, .(species, isolate_group, genome, seq,
  coords = "NA", strand = "+", copy_id, tier = "A", source = "RefSeq complete genome",
  retrieval_date = "2026-11-19", checksum = "see results/genome_16s_copies.csv",
  taxonomy_version = "NCBI as retrieved")])
validate_reference_store(store)
cat(sprintf("store: %d copies  %d genomes  %d isolate groups  %d species\n",
            nrow(store), uniqueN(store$genome), uniqueN(store$isolate_group),
            uniqueN(store$species)))

pnl <- panel(target, neigh, habitat = "soil", neighbour_source = "declared")
assays <- list(
  assay("V4_515F_806R", "GTGYCAGCMGCCGCGGTAA", "GGACTACNVGGGTWTCTAAT",
        read_layout = "PE", read_length = 250L, min_merge_overlap = 20L),
  assay("V1V3_27F_534R", "AGAGTTTGATCMTGGCTCAG", "ATTACCGCGGCTGCTGG",
        read_layout = "PE", read_length = 300L, min_merge_overlap = 20L),
  assay("V3V4_341F_806R", "CCTACGGGNGGCWGCAG", "GGACTACNVGGGTWTCTAAT",
        read_layout = "PE", read_length = 300L, min_merge_overlap = 20L))

cat("\npanel depth (isolate groups per member):\n")
print(panel_depth(pnl, store))

t0 <- Sys.time()
res <- resolve(pnl, assays, store, max_mismatch = 2L)
cat(sprintf("\nresolve() on %d copies x %d assays in %.1f s\n",
            nrow(store), length(assays), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
cat("unit of the returned object:", unit_of(res), "\n")
print(res)
print(as.data.table(res)[, .(assay, ceiling, min_depth, mean_depth, n_observations,
                             n_amplified, n_failed, collision_fraction,
                             n_colliding_haplotypes)])
cat("\ntie-set at the D8 tolerance of 0.01: ",
    paste(as.character(tie_set(res, 0.01)), collapse = ", "), "\n")
cat("min_depth present on every row:", !anyNA(res$min_depth), "\n")
fwrite(res, "results/a2_8_smoke_streptomyces.csv")
