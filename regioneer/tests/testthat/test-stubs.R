# Every engine function that is still a stub names the activity which will implement it, so a
# caller is told what is outstanding rather than getting a bare error.
#
# references_build() left this list when A2.2 implemented references.R, and primers_load()
# and iupac_expand() left it when A2.3 implemented primers.R, both on 19 November 2026.
# ispcr() and assays_extract() left it when A2.4 implemented ispcr.R, and
# ceiling_fold_matched() when A2.7 implemented ceiling.R, and haplotypes_extract() when
# A2.5 implemented haplotypes.R, all on 23 November 2026. abstain() left it when A2.9
# implemented abstain.R on 25 November 2026, once D59, D60, D61 and D65 settled the unit, the
# secondary tolerance, the depth values and the taxonomic case. report_write() left it in the
# same activity, once D21's provenance fields and D59's required and forbidden sentences were
# settled enough to enforce in code. cli_main() left it the same day, once the verbs it
# dispatches to had something to dispatch to. panels_validate() left it the same day under
# A2.2, leaving benchmark_run() alone: that is Stage 7 work and not this week's.

test_that("engine functions stop and name their activity", {
  stubs <- list(
    benchmark_run = function() benchmark_run("x")
  )
  for (nm in names(stubs)) {
    err <- expect_error(stubs[[nm]](), "not implemented", info = nm)
    expect_match(conditionMessage(err), "A[0-9]", info = nm)
  }
})

# The CLI verb-set guard moved to test-cli.R when A2.9 implemented cli_main(), so the whole
# command-line contract is checked in one file.

test_that("the verdict set matches D8", {
  expect_setequal(verdicts(), c("resolvable", "not_resolvable", "insufficient_evidence"))
})
