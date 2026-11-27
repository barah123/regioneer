suppressPackageStartupMessages({library(brms); library(data.table); library(jsonlite)})
g <- fromJSON("/Users/phil/Desktop/Research papers/gLM/Benchmarking Genomic Embeddings for 16S Discrimination/benchmarking manuscript/results/step2_reference_incompleteness.json")
d <- as.data.table(g$rows)[, .(block, span, depth, rep, bias)]
d[, depth_f := factor(depth)]
cat("rows", nrow(d), " blocks", uniqueN(d$block), "\n")
f <- bf(bias ~ depth_f + (1 | block), sigma ~ depth_f + (1 | block))
t0 <- Sys.time()
m <- brm(f, data = d[block %in% sort(unique(d$block))[1:10]], family = gaussian(),
         chains = 2, iter = 1000, warmup = 500, cores = 2, refresh = 0, seed = 1,
         backend = "rstan")
cat(sprintf("FIRST FIT (incl. compile): %.1f s\n", as.numeric(difftime(Sys.time(), t0, units="secs"))))
t1 <- Sys.time()
m2 <- update(m, newdata = d[block %in% sort(unique(d$block))[11:20]], recompile = FALSE,
             chains = 2, iter = 1000, warmup = 500, cores = 2, refresh = 0, seed = 2)
cat(sprintf("REFIT via update(): %.1f s\n", as.numeric(difftime(Sys.time(), t1, units="secs"))))
saveRDS(m, "/private/tmp/claude-503/-Users-phil-Desktop-Research-papers-Regioneer/be13dd24-fb7f-4def-8b78-74e8cd9942a1/scratchpad/m_probe.rds")
