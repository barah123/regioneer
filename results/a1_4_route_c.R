# A1.4 route (c) - random intercept by block + depth-varying dispersion, LOBO.
# Declared comparator, not a simplification: its predictive interval for an unseen block is
# sqrt(tau^2 + sigma^2(depth)), carrying between-block intercept variance that complete
# pooling (sigma(depth) alone) omits.
# Resampling: leave-one-block-out, 20 folds, superseding the 1,000-split specification.
suppressPackageStartupMessages({library(glmmTMB); library(data.table); library(jsonlite)})

G <- "/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json"
d <- as.data.table(fromJSON(G)$rows)[, .(block, span, depth, rep, bias)]
d[, depth_f := factor(depth)][, bias_pp := bias * 100]   # percentage points of the ceiling
blocks <- sort(unique(d$block)); depths <- c(2,3,5,10,20)

# ---- check what the dispersion model returns on this scale --------------------------------
m0 <- glmmTMB(bias_pp ~ depth_f + (1|block), dispformula = ~ depth_f, data = d)
sig0 <- exp(model.matrix(~ depth_f, data.frame(depth_f = factor(depths, levels = levels(d$depth_f)))) %*% fixef(m0)$disp)
obs <- d[, .(sd = sd(bias_pp)), by = depth][order(match(depth, depths))]
cat("dispersion model check - predicted sigma vs observed SD, percentage points\n")
for (i in seq_along(depths))
  cat(sprintf("  depth %-3d predicted %.3f   observed %.3f\n", depths[i], sig0[i], obs$sd[i]))
cat("\n")

# ---- LOBO ---------------------------------------------------------------------------------
Z2 <- qnorm(0.975); Z1 <- qnorm(0.95)
res <- rbindlist(lapply(blocks, function(b) {
  tr <- d[block != b]; te <- d[block == b]
  m <- glmmTMB(bias_pp ~ depth_f + (1|block), dispformula = ~ depth_f, data = tr)
  tau <- attr(VarCorr(m)$cond$block, "stddev")[[1]]
  X <- model.matrix(~ depth_f, te)
  mu <- as.vector(X %*% fixef(m)$cond)
  sg <- as.vector(exp(X %*% fixef(m)$disp))
  psd <- sqrt(tau^2 + sg^2)
  data.table(held_out_block = b, depth = te$depth, span = te$span, y = te$bias_pp,
             mu = mu, tau = tau, sigma = sg, pred_sd = psd,
             lo2 = mu - Z2*psd, hi2 = mu + Z2*psd, lo1 = mu - Z1*psd,
             width2 = 2*Z2*psd,
             cov2 = as.integer(te$bias_pp >= mu - Z2*psd & te$bias_pp <= mu + Z2*psd),
             cov1 = as.integer(te$bias_pp >= mu - Z1*psd))
}))
fwrite(res, "results/hier_coverage.csv")
saveRDS(list(full_model = m0, note = "LOBO fold models are refit in the script; this is the all-data fit"),
        "results/hier_model.rds")

perfold <- res[, .(n = .N, cov_two_sided = mean(cov2), cov_one_sided_lower = mean(cov1),
                   median_width = median(width2), tau = tau[1]), by = held_out_block][order(cov_two_sided)]
cat("per-fold out-of-sample coverage (held-out block never in the fit)\n")
print(perfold)
cat(sprintf("\nFOLDS: %d\n", nrow(perfold)))
cat(sprintf("two-sided 95%% coverage : median %.4f  quartiles %.4f / %.4f  min %.4f  mean %.4f\n",
            median(perfold$cov_two_sided), quantile(perfold$cov_two_sided,.25),
            quantile(perfold$cov_two_sided,.75), min(perfold$cov_two_sided), mean(perfold$cov_two_sided)))
cat(sprintf("one-sided 95%% lower    : median %.4f  quartiles %.4f / %.4f  min %.4f  mean %.4f\n",
            median(perfold$cov_one_sided_lower), quantile(perfold$cov_one_sided_lower,.25),
            quantile(perfold$cov_one_sided_lower,.75), min(perfold$cov_one_sided_lower),
            mean(perfold$cov_one_sided_lower)))
cat(sprintf("pooled over all %d held-out rows: two-sided %.4f   one-sided lower %.4f\n",
            nrow(res), mean(res$cov2), mean(res$cov1)))
cat(sprintf("median two-sided interval width: %.3f pp   (range %.3f to %.3f)\n",
            median(res$width2), min(res$width2), max(res$width2)))
cat(sprintf("tau (between-block intercept SD) across folds: %.4f to %.4f pp\n",
            min(perfold$tau), max(perfold$tau)))
cat("\nby depth, pooled across folds\n")
print(res[, .(n = .N, two_sided = round(mean(cov2),4), one_sided = round(mean(cov1),4),
              width = round(median(width2),3), sigma = round(median(sigma),3),
              tau = round(median(tau),3)), by = depth][order(match(depth, depths))])
