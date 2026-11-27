# A1.2 re-run under D22 - row-level logistic models with a panel random effect.
# Modelling estimand: wrong-call rate among evaluations whose truth is NOT resolvable.
suppressPackageStartupMessages({library(lme4); library(data.table)})
set.seed(20261119)

d <- fread("results/ragged_depth_k.csv")
d <- d[resolvable_full == 0]
d[, thinned_role := factor(thinned_role, levels = c("neighbour", "target"))]
d[, k_f := factor(k_thinned)]
for (v in c("min_depth", "mean_depth", "thinned_full_depth_mean"))
  d[[paste0("z_", v)]] <- as.numeric(scale(d[[v]]))

cat(sprintf("modelling rows: %d   panels: %d   wrong-call rate: %.4f\n",
            nrow(d), uniqueN(d$panel), mean(d$wrong_call)))
cat(sprintf("r(min_depth, mean_depth) = %.4f\n\n", cor(d$min_depth, d$mean_depth)))

ctrl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
forms <- list(
  M1_min        = wrong_call ~ z_min_depth + thinned_role + z_thinned_full_depth_mean + (1 | panel),
  M2_mean       = wrong_call ~ z_mean_depth + thinned_role + z_thinned_full_depth_mean + (1 | panel),
  M3_both       = wrong_call ~ z_min_depth + z_mean_depth + thinned_role + z_thinned_full_depth_mean + (1 | panel),
  M4_both_plus_k= wrong_call ~ z_min_depth + z_mean_depth + k_f + thinned_role + z_thinned_full_depth_mean + (1 | panel)
)
fits <- list()
for (nm in names(forms)) {
  t0 <- Sys.time()
  fits[[nm]] <- glmer(forms[[nm]], data = d, family = binomial, control = ctrl, nAGQ = 0)
  cat(sprintf("%-15s AIC %9.1f   fitted in %.1fs\n", nm, AIC(fits[[nm]]),
              as.numeric(difftime(Sys.time(), t0, units = "secs"))))
}
cat("\n--- coefficients (standardised predictors, log-odds) ---\n")
for (nm in names(fits)) {
  cat("\n", nm, "\n", sep = "")
  print(round(summary(fits[[nm]])$coefficients, 4))
}
cat("\n--- AIC comparison, the D22 contrast ---\n")
cat(sprintf("M1 min only   AIC %9.1f\n", AIC(fits$M1_min)))
cat(sprintf("M2 mean only  AIC %9.1f\n", AIC(fits$M2_mean)))
cat(sprintf("difference (min - mean): %+.1f\n", AIC(fits$M1_min) - AIC(fits$M2_mean)))
cat(sprintf("M3 both       AIC %9.1f  (vs best single: %+.1f)\n",
            AIC(fits$M3_both), AIC(fits$M3_both) - min(AIC(fits$M1_min), AIC(fits$M2_mean))))
cat(sprintf("M4 both + k   AIC %9.1f\n", AIC(fits$M4_both_plus_k)))

# out-of-sample, 10/10 block splits
cat("\n--- out-of-sample on held-out panels, 10/10 splits ---\n")
# FORCED DEVIATION: conditioning on truth-not-resolvable leaves only 8 panels, not 20, so a
# 10/10 split is impossible. Split 4/4 instead and record it. This is forced by the data.
panels <- sort(unique(d$panel)); NS <- 200
cat(sprintf("panels available in the modelling set: %d -> splits are %d/%d, not 10/10\n",
            length(panels), length(panels) %/% 2, length(panels) - length(panels) %/% 2))
ll <- matrix(NA_real_, NS, 2); colnames(ll) <- c("M1_min", "M2_mean")
auc <- ll
auc_fun <- function(y, p) { r <- rank(p); n1 <- sum(y == 1); n0 <- sum(y == 0)
  if (n1 == 0 || n0 == 0) return(NA_real_); (sum(r[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0) }
for (s in seq_len(NS)) {
  tr_p <- sample(panels, length(panels) %/% 2); tr <- d[panel %in% tr_p]; te <- d[!panel %in% tr_p]
  for (j in seq_along(c("M1_min", "M2_mean"))) {
    nm <- c("M1_min", "M2_mean")[j]
    f <- try(glmer(forms[[nm]], data = tr, family = binomial, control = ctrl, nAGQ = 0), silent = TRUE)
    if (inherits(f, "try-error")) next
    p <- predict(f, newdata = te, type = "response", re.form = NA)
    p <- pmin(pmax(p, 1e-6), 1 - 1e-6)
    ll[s, j] <- -mean(te$wrong_call * log(p) + (1 - te$wrong_call) * log(1 - p))
    auc[s, j] <- auc_fun(te$wrong_call, p)
  }
}
q <- function(x) sprintf("%.4f [%.4f, %.4f]", median(x, na.rm = TRUE),
                         quantile(x, .25, na.rm = TRUE), quantile(x, .75, na.rm = TRUE))
cat(sprintf("splits: %d\n", NS))
cat(sprintf("held-out log-loss  M1 min  %s\n", q(ll[, 1])))
cat(sprintf("held-out log-loss  M2 mean %s   (lower is better)\n", q(ll[, 2])))
cat(sprintf("held-out AUC       M1 min  %s\n", q(auc[, 1])))
cat(sprintf("held-out AUC       M2 mean %s   (higher is better)\n", q(auc[, 2])))
dll <- ll[, 1] - ll[, 2]
cat(sprintf("per-split log-loss difference (min - mean): median %+.4f; min is better in %.1f%% of splits\n",
            median(dll, na.rm = TRUE), 100 * mean(dll < 0, na.rm = TRUE)))
cat("\n--- predictor correlations in the modelling set ---\n")
num <- d[, .(min_depth, mean_depth, k_thinned, thinned_full_depth_mean,
             role_target = as.integer(thinned_role == "target"))]
print(round(cor(num), 3))
cat("\n--- panel random-effect SD by model ---\n")
for (nm in names(fits))
  cat(sprintf("%-15s SD(panel) = %.4f\n", nm, sqrt(unlist(VarCorr(fits[[nm]]))[1])))
cat("\n--- per-panel wrong-call rate (8 panels, the clusters) ---\n")
print(d[, .(rows = .N, wrong = round(mean(wrong_call), 4)), by = panel][order(-rows)])
saveRDS(list(fits = fits, ll = ll, auc = auc), "results/a1_2b_models.rds")
