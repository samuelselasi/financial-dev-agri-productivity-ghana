# scripts/01_fetch_wdi.R
suppressPackageStartupMessages(library(WDI))

vars <- c(
  AGP = "NV.AGR.TOTL.KD",     # Agricultural value added (constant 2015 USD)
  FD  = "FS.AST.PRVT.GD.ZS",  # Domestic credit to private sector (% of GDP)
  GCF = "NE.GDI.TOTL.ZS",     # Gross capital formation (% of GDP)
  INF = "FP.CPI.TOTL.ZG",     # Inflation, consumer prices (annual %)
  EXR = "PA.NUS.FCRF",        # Official exchange rate (LCU per USD)
  LAB = "SL.AGR.EMPL.ZS"      # Employment in agriculture (% of total)
)

wdi <- WDI(country = "GH", indicator = vars, start = 1990, end = 2023)
dir.create("data/raw", showWarnings = FALSE, recursive = TRUE)
write.csv(wdi, "data/raw/wdi_data.csv", row.names = FALSE)

cat("WDI saved -> data/raw/wdi_data.csv\n")