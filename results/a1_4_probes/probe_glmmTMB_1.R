suppressPackageStartupMessages({library(glmmTMB); library(data.table); library(jsonlite)})
g <- fromJSON("/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json")
d <- as.data.table(g$rows)[, .(block, depth, bias)]
d[, depth_f := factor(depth)]
cat("rows", nrow(d), "blocks", uniqueN(d$block), "\n\n")
t0 <- Sys.time()
m <- glmmTMB(bias ~ depth_f + (1 | block), dispformula = ~ depth_f + (1 | block), data = d)
el <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
cat(sprintf("glmmTMB location-scale fit on all 8,000 rows: %.1f s\n", el))
cat("converged:", m$fit$convergence == 0, " message:", m$fit$message, "\n\n")
print(summary(m)$varcor)
cat("\nfixed effects (conditional model):\n"); print(round(summary(m)$coefficients$cond, 5))
cat("\nfixed effects (dispersion model, log sigma):\n"); print(round(summary(m)$coefficients$disp, 5))
cat(sprintf("\nprojected cost of 1,000 refits on half the data: %.1f minutes\n", 1000 * el * 0.6 / 60))
