# scripts/00_setup.R
# Install/load all required packages (idempotent)

req <- c(
  "tidyverse","WDI","readxl","writexl","quantmod",
  "lmtest","tseries","urca","dynlm","ARDL",
  "ggplot2","car","forecast","stargazer","scales","zoo",
  "strucchange","sandwich"
)

is_installed <- function(p) p %in% rownames(installed.packages())
to_install <- req[!vapply(req, is_installed, logical(1))]
if (length(to_install)) install.packages(to_install, repos = "https://cloud.r-project.org")

invisible(lapply(req, library, character.only = TRUE))

# ensure folders
dir.create("data", showWarnings = FALSE)
dir.create("data/raw", showWarnings = FALSE, recursive = TRUE)
dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
dir.create("outputs/tables", showWarnings = FALSE, recursive = TRUE)
dir.create("outputs/figures", showWarnings = FALSE, recursive = TRUE)

cat("setup complete\n")