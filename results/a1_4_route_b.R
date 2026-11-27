# A1.4 route (b) - regroup to the (block, span) pair, 80 groups, with a block-level random
# effect on the residual variance. Unit correction: resolvable_full is fixed per (block, span),
# so the pair is the natural grouping unit for a variance-of-variances.
# Held-out units are whole BLOCKS (all four spans), so no held-out sequence is in the fit.
suppressPackageStartupMessages({library(glmmTMB); library(data.table); library(jsonlite)})
G <- "/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json"
d <- as.data.table(fromJSON(G)$rows)[, .(block, span, depth, bias)]
d[, depth_f := factor(depth)][, bias_pp := bias*100][, bs := paste(block, span, sep="|")]
cat(sprintf("rows %d  blocks %d  (block,span) groups %d\n", nrow(d), uniqueN(d$block), uniqueN(d$bs)))
z <- d[, .(sd = sd(bias_pp)), by = bs][order(sd)]
cat(sprintf("groups with zero dispersion (sd < 1e-8): %d of %d\n\n", sum(z$sd < 1e-8), nrow(z)))

fit <- function(dat) suppressWarnings(try(glmmTMB(
  bias_pp ~ depth_f + (1|bs), dispformula = ~ depth_f + (1|bs), data = dat), silent = TRUE))
m <- fit(d)
ok <- !inherits(m, "try-error") && m$fit$convergence == 0 && !any(is.na(sqrt(diag(vcov(m)$cond))))
cat(sprintf("FULL FIT at 80 groups: converged=%s  SEs finite=%s\n",
            if (inherits(m,"try-error")) "error" else m$fit$convergence == 0,
            if (inherits(m,"try-error")) "-" else !any(is.na(sqrt(diag(vcov(m)$cond))))))
if (ok) {
  v <- VarCorr(m)
  cat(sprintf("  SD(group) mean = %.4f   SD(group) log-sigma = %.4f\n",
              attr(v$cond$bs,"stddev"), attr(v$disp$bs,"stddev")))
}

# same test excluding the zero-dispersion groups, to separate "weak identification" from
# "point mass at zero". Diagnostic only.
keep <- z[sd >= 1e-8]$bs
m2 <- fit(d[bs %in% keep])
cat(sprintf("\nEXCLUDING the %d zero-dispersion groups (%d groups left): converged=%s  SEs finite=%s\n",
            sum(z$sd < 1e-8), length(keep),
            if (inherits(m2,"try-error")) "error" else m2$fit$convergence == 0,
            if (inherits(m2,"try-error")) "-" else !any(is.na(sqrt(diag(vcov(m2)$cond))))))
if (!inherits(m2,"try-error") && m2$fit$convergence == 0) {
  v2 <- VarCorr(m2)
  cat(sprintf("  SD(group) mean = %.4f   SD(group) log-sigma = %.4f\n",
              attr(v2$cond$bs,"stddev"), attr(v2$disp$bs,"stddev")))
}
saveRDS(list(full = m, nonzero_only = m2), "results/a1_4_route_b.rds")
