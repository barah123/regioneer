# Package-level infrastructure, added by A2.2.
#
# data.table's `:=` and `by=` evaluate columns in a non-standard way and refuse to run from a
# package that has not declared itself data.table-aware. This flag is the documented way to
# declare it: see vignette("datatable-importing").
.datatable.aware <- TRUE

#' @importFrom data.table :=
NULL

# Column names evaluated inside data.table expressions are not visible to R CMD check as
# bindings. Declaring them here keeps the check clean without changing any behaviour.
utils::globalVariables(c(
  ".N", "isolate_group", "n_retained", "declared_taxon", "reconciled_taxon",
  "n_seq", "sequence", "n", "n_species",
  "failure_code", "genome", "haplotype", "insert", "ok", "species", "assay", "isolate_group",
  "ig_weight", "sp_weight", "w", "weight", "weight_at_risk", "cls", "collides"
))
