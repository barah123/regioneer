suppressPackageStartupMessages({library(glmmTMB); library(data.table); library(jsonlite)})
g <- fromJSON("/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json")
d <- as.data.table(g$rows)[, .(block, depth, bias)]
d[, depth_f := factor(depth)][, bias_pp := bias * 100]
cat(sprintf("bias: mean %.5f sd %.5f   bias_pp: mean %.3f sd %.3f\n\n",
            mean(d$bias), sd(d$bias), mean(d$bias_pp), sd(d$bias_pp)))
probe <- function(lab, form, disp, dat) {
  t0 <- Sys.time()
  m <- suppressWarnings(try(glmmTMB(form, dispformula = disp, data = dat), silent = TRUE))
  el <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  if (inherits(m, "try-error")) { cat(sprintf("%-42s ERROR\n", lab)); return(invisible(NULL)) }
  ok <- m$fit$convergence == 0 && !any(is.na(sqrt(diag(vcov(m)$cond))))
  cat(sprintf("%-42s %5.1fs  converged=%-5s  SEs=%-5s\n", lab, el,
              m$fit$convergence == 0, !any(is.na(sqrt(diag(vcov(m)$cond))))))
  if (ok) {
    cat("    mean model:      ", paste(sprintf("%s=%.3f", names(fixef(m)$cond), fixef(m)$cond), collapse="  "), "\n")
    cat("    log-sigma model: ", paste(sprintf("%s=%.3f", names(fixef(m)$disp), fixef(m)$disp), collapse="  "), "\n")
    v <- VarCorr(m)
    cat(sprintf("    SD(block) mean = %.4f   SD(block) log-sigma = %.4f\n",
                attr(v$cond$block,"stddev"), attr(v$disp$block,"stddev")))
  }
  invisible(m)
}
cat("response on the raw ceiling scale:\n")
probe("full: (1|block) in mean and sigma", bias ~ depth_f + (1|block), ~ depth_f + (1|block), d)
cat("\nresponse rescaled to percentage points (x100, a reparameterisation):\n")
m <- probe("full: (1|block) in mean and sigma", bias_pp ~ depth_f + (1|block), ~ depth_f + (1|block), d)
cat("\ndiagnostic only - which component breaks (NOT a result):\n")
probe("random intercept only, fixed sigma", bias_pp ~ depth_f + (1|block), ~ depth_f, d)
probe("random sigma only, fixed mean", bias_pp ~ depth_f, ~ depth_f + (1|block), d)
if (!is.null(m)) saveRDS(m, "/private/tmp/claude-503/-Users-phil-Desktop-Research-papers-Regioneer/be13dd24-fb7f-4def-8b78-74e8cd9942a1/scratchpad/tmb_full.rds")
