#' Columns of a collision table
#'
#' @return A character vector of required column names.
#' @export
collision_columns <- function() {
  c("haplotype", "species", "weight")
}

#' Construct a collision table
#'
#' One row is one observed haplotype carried by one species, with the weight that haplotype
#' attracts for that species. Weights are species balanced per Stage 2.3 rule 5: half to the
#' target and half spread equally across neighbour species, so neither the number of
#' neighbours nor one over-sequenced species dominates. The unit of analysis is the haplotype.
#'
#' @param tbl A `data.frame` with columns `haplotype`, `species`, `weight`.
#' @return An object of class `collision_table` with `unit = "haplotype"`.
#' @export
collision_table <- function(tbl) {
  cols <- collision_columns()
  if (!is.data.frame(tbl)) cli::cli_abort("{.arg tbl} must be a data.frame or data.table.")
  missing <- setdiff(cols, names(tbl))
  if (length(missing)) cli::cli_abort("{.arg tbl} is missing column{?s}: {.field {missing}}.")
  out <- data.table::as.data.table(tbl)[, cols, with = FALSE]
  data.table::setattr(out, "class", c("collision_table", class(out)))
  set_unit(out, "haplotype")
}

#' @describeIn collision_table Validate a collision table.
#' @param x A `collision_table`.
#' @export
validate_collision_table <- function(x) {
  if (!inherits(x, "collision_table")) cli::cli_abort("Not a {.cls collision_table}.")
  if (!identical(unit_of(x), "haplotype")) cli::cli_abort("Missing or wrong {.field unit} attribute.")
  if (any(x$weight < 0)) cli::cli_abort("Weights must not be negative.")
  if (anyDuplicated(x[, c("haplotype", "species"), with = FALSE])) {
    cli::cli_abort("A (haplotype, species) pair appears twice; weights must be aggregated first.")
  }
  invisible(x)
}

#' @describeIn collision_table Print a collision table.
#' @param ... Unused.
#' @export
print.collision_table <- function(x, ...) {
  cli::cli_text("{.cls collision_table}  unit: {.val {unit_of(x)}}")
  shared <- sum(table(x$haplotype) > 1L)
  cli::cli_text("{data.table::uniqueN(x$haplotype)} haplotypes  {shared} shared by more than one species")
  invisible(x)
}

#' Build the collision table for a panel at one assay
#'
#' Maps each observed haplotype to the species carrying it, with species-balanced weights.
#' A haplotype carried by both the target and a neighbour is a **collision**: no deterministic
#' method can tell those organisms apart on that sequence, which is what drives the ceiling
#' down.
#'
#' Weights are computed at the **isolate-group** level, not the copy level. A genome with seven
#' near-identical 16S copies is one organism, and letting its copies vote seven times would
#' overstate its contribution. Within a species the weight is divided equally across isolate
#' groups, and within an isolate group equally across its distinct haplotypes.
#'
#' @param obs An [observation] table from [ispcr()], carrying a `species` column.
#' @param pnl A [panel] naming the target and neighbours.
#' @param store A [reference_store], used to resolve isolate groups.
#' @return A [collision_table].
#' @export
collisions_build <- function(obs, pnl, store) {
  validate_observation(obs)
  validate_panel(pnl)
  validate_reference_store(store)
  d <- data.table::as.data.table(obs)
  if (!"species" %in% names(d)) cli::cli_abort("{.arg obs} needs a {.field species} column.")

  members <- c(pnl$target, pnl$neighbours)
  present <- unique(as.character(d$species))
  unknown <- setdiff(present, members)
  if (length(unknown)) {
    cli::cli_abort(c("{length(unknown)} species in the observations {?is/are} not declared in the panel: {.val {unknown}}.",
                     "i" = "An undeclared species is reported, never folded into the neighbour set."))
  }
  absent <- setdiff(members, present)
  if (length(absent)) {
    cli::cli_warn(c("{length(absent)} declared panel member{?s} contributed no amplified observation: {.val {absent}}.",
                    "i" = "This lowers the panel's effective neighbour count and is recorded, not silently ignored."))
  }

  d <- d[is.na(failure_code)]
  if (!nrow(d)) cli::cli_abort("No observation amplified: the collision table is undefined.")
  ig <- unique(data.table::as.data.table(store)[, c("genome", "isolate_group"), with = FALSE])
  d <- merge(d, ig, by = "genome", all.x = TRUE)
  if (anyNA(d$isolate_group)) {
    cli::cli_abort("Some observations have no isolate group in the reference store.")
  }
  d[, "haplotype" := haplotype_hash(insert)]

  # one row per (species, isolate_group, haplotype): a genome's repeated copies do not vote twice
  u <- unique(d[, c("species", "isolate_group", "haplotype"), with = FALSE])
  is_t <- u$species == pnl$target
  n_nb <- data.table::uniqueN(u$species[!is_t])
  if (!any(is_t)) cli::cli_abort("The target contributed no amplified observation.")
  if (!n_nb) cli::cli_abort("No neighbour contributed an amplified observation.")

  u[, "sp_weight" := ifelse(species == pnl$target, 0.5, 0.5 / n_nb)]
  u[, "ig_weight" := sp_weight / data.table::uniqueN(isolate_group), by = "species"]
  u[, "weight" := ig_weight / .N, by = c("species", "isolate_group")]

  agg <- u[, list(weight = sum(weight)), by = c("haplotype", "species")]
  collision_table(agg[order(haplotype, species)])
}

#' Which haplotypes are shared across the target boundary
#'
#' A haplotype carried only by neighbours is not a collision for the target: it costs nothing.
#' Only haplotypes carried by **both** the target and at least one neighbour are collisions.
#'
#' @param ct A [collision_table].
#' @param target The target taxon.
#' @return A `data.table` of colliding haplotypes with the species sharing them and the weight
#'   at stake, with `unit = "haplotype"`.
#' @export
collisions_shared <- function(ct, target) {
  validate_collision_table(ct)
  d <- data.table::as.data.table(ct)
  if (!target %in% d$species) {
    cli::cli_abort("Target {.val {target}} carries no haplotype in this collision table.")
  }
  t_haps <- d[species == target]$haplotype
  n_haps <- d[species != target]$haplotype
  shared <- intersect(t_haps, n_haps)
  out <- d[haplotype %in% shared, list(
    n_species = data.table::uniqueN(species),
    species_sharing = paste(sort(unique(species)), collapse = "|"),
    target_weight = sum(weight[species == target]),
    neighbour_weight = sum(weight[species != target]),
    weight_at_risk = min(sum(weight[species == target]), sum(weight[species != target]))
  ), by = "haplotype"]
  set_unit(out[order(-weight_at_risk, haplotype)], "haplotype")
}

#' Ceiling implied by a collision table
#'
#' The weights are already species balanced, so the ceiling follows directly: every haplotype
#' keeps its largest class weight and loses the rest. Identical in form to
#' [ceiling_one_fold()], and used when the collision table has already been built.
#'
#' @param ct A [collision_table].
#' @param target The target taxon.
#' @return A single number, with `unit = "fold"`.
#' @export
ceiling_from_collisions <- function(ct, target) {
  validate_collision_table(ct)
  d <- data.table::as.data.table(ct)
  d[, "cls" := ifelse(species == target, "target", "neighbour")]
  per <- d[, list(w = sum(weight)), by = c("haplotype", "cls")]
  num <- sum(per[, list(m = max(w)), by = "haplotype"]$m)
  tot <- sum(d$weight)
  if (tot <= 0) cli::cli_abort("Total weight is zero.")
  v <- num / tot
  if (v > 1 + 1e-8 || v < -1e-8) {
    cli::cli_abort("Ceiling computed as {v}, outside [0, 1]. This is a bug, not a rounding error.")
  }
  set_unit(min(max(v, 0), 1), "fold")
}
