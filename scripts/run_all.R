# scripts/run_all.R
scripts <- c(
  "scripts/00_setup.R",
  "scripts/01_fetch_wdi.R",
  "scripts/02_merge_clean.R",
  "scripts/03_ardl_pipeline.R"
)

for (s in scripts) {
  cat("\n\n=== RUNNING:", s, "===\n")
  source(s, echo = TRUE, max.deparse.length = Inf)
}
cat("\n\nAll steps done.\n")