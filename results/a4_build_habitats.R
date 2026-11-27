# A4 parts 1 and 2 - build the habitat species tables.
#
# Sources fixed by D35. Membership rule by D34: detection prevalence, union across declared
# surveys, reported at both the 25% cut and the 10% sensitivity cut. Exclusions and the
# prevalence definition by D36.
#
# Writes one tab-separated file per habitat into habitat_panels/, with per-row provenance.
suppressPackageStartupMessages({
  library(curatedMetagenomicData); library(dplyr); library(SummarizedExperiment)
  library(data.table)
})

OUT <- "habitat_panels"
TODAY <- "2026-11-23"
CMD_VER <- as.character(packageVersion("curatedMetagenomicData"))
PREV_DEF <- paste0("non-zero MetaPhlAn relative abundance in the sample; ",
                   "curatedMetagenomicData ", CMD_VER)

# D36(a): 16S does not amplify eukaryotes. Only bacteria and archaea enter a panel.
is_prokaryote <- function(se) {
  rd <- as.data.frame(rowData(se))
  k <- if ("kingdom" %in% names(rd)) rd$kingdom else if ("superkingdom" %in% names(rd)) rd$superkingdom else NULL
  if (is.null(k)) return(rep(NA, nrow(se)))
  k %in% c("Bacteria", "Archaea", "k__Bacteria", "k__Archaea")
}

build <- function(label, filt) {
  md <- sampleMetadata |> filter(!!!filt)
  cat(sprintf("\n%-12s %5d samples  %2d studies\n", label, nrow(md), length(unique(md$study_name))))
  se <- suppressWarnings(suppressMessages(
    md |> returnSamples("relative_abundance", rownames = "short")))
  a <- assay(se)
  pro <- is_prokaryote(se)
  n_euk <- sum(!pro, na.rm = TRUE)
  cat(sprintf("             %d taxa, %d eukaryote rows removed (D36a)\n", nrow(a), n_euk))
  a <- a[which(pro), , drop = FALSE]
  prev <- rowMeans(a > 0)
  sp <- sub("^species:", "", rownames(a))
  keep <- prev >= 0.10                       # keep down to the sensitivity cut
  out <- data.table(
    habitat = label,
    species = sp[keep],
    prevalence = round(unname(prev[keep]), 6),
    n_samples = ncol(a),
    survey = paste0("curatedMetagenomicData union of ",
                    length(unique(md$study_name)), " studies: ",
                    paste(sort(unique(md$study_name)), collapse = ",")),
    survey_doi = "10.1038/nmeth.4468",
    prevalence_definition = PREV_DEF,
    taxonomy_version = paste0("MetaPhlAn via curatedMetagenomicData ", CMD_VER),
    retrieval_date = TODAY)
  setorder(out, -prevalence)
  f <- file.path(OUT, paste0(label, ".tsv"))
  fwrite(out, f, sep = "\t")
  cat(sprintf("             >=25%%: %3d species   >=10%%: %3d species   -> %s\n",
              sum(out$prevalence >= 0.25), nrow(out), f))
  invisible(out)
}

dir.create(OUT, showWarnings = FALSE)
res <- list(
  adult_gut  = build("adult_gut",  rlang::quos(body_site == "stool",
                                               age_category %in% c("adult", "senior"))),
  infant_gut = build("infant_gut", rlang::quos(body_site == "stool",
                                               age_category %in% c("newborn", "child"))),
  oral       = build("oral",       rlang::quos(body_site == "oralcavity")),
  skin       = build("skin",       rlang::quos(body_site == "skin")))
cat("\ndone\n")
