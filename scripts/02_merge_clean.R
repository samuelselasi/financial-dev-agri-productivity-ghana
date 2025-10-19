# scripts/02_merge_clean.R
suppressPackageStartupMessages({
  library(tidyverse); library(zoo)
})

# Helpers
safe_log <- function(x) ifelse(is.finite(x) & x > 0, log(x), NA_real_)
safe_log_inf <- function(pct) ifelse(is.finite(pct), log1p(pct/100), NA_real_)  # log(1+INF%)

# 1) Read raw sources
wdi <- read.csv("data/raw/wdi_data.csv")

# These two files must already be in data/raw/ (you said you have them)
lab_raw <- read.csv("data/raw/agri_labour.csv")         # FAOSTAT-like
exr_raw <- read.csv("data/raw/exr_inflation.csv")       # monthly EXR/INF table

# 2) Clean WDI (baseline)
wdi_clean <- wdi %>%
  select(country, iso2c, year, AGP, FD, GCF, INF, EXR, LAB) %>%
  mutate(year = as.integer(year))

# 3) Clean labour (FAOSTAT style): keep Ghana + employment/agric rows
lab_candidates <- lab_raw
if ("Area" %in% names(lab_candidates))
  lab_candidates <- lab_candidates %>% filter(Area == "Ghana")
if ("Indicator" %in% names(lab_candidates))
  lab_candidates <- lab_candidates %>%
    filter(grepl("employment.*agric", Indicator, ignore.case = TRUE) |
           grepl("agric.*employment", Indicator, ignore.case = TRUE))

# Must have Year & Value; if not, stop with a clear message
stopifnot(all(c("Year","Value") %in% names(lab_candidates)))

lab_clean <- lab_candidates %>%
  transmute(year = as.integer(Year),
            LAB_FAO = suppressWarnings(as.numeric(Value))) %>%
  distinct(year, .keep_all = TRUE)

# 4) Clean EXR/INF monthly: expect Year, Variables, Jan..Dec
monthly_cols <- intersect(names(exr_raw),
                          c("Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"))
stopifnot(all(c("Year","Variables") %in% names(exr_raw)), length(monthly_cols) >= 1)

exr_long <- exr_raw %>%
  pivot_longer(all_of(monthly_cols), names_to = "month", values_to = "val") %>%
  mutate(val = suppressWarnings(as.numeric(val)))

exr_annual <- exr_long %>%
  group_by(Year, Variables) %>%
  summarise(value = mean(val, na.rm = TRUE), .groups = "drop")

# capture EXR and INF by name patterns (customize if your 'Variables' names differ)
exr_rate <- exr_annual %>%
  filter(grepl("exch|usd|ghs|fx", Variables, ignore.case = TRUE)) %>%
  transmute(year = as.integer(Year), EXR_ext = value) %>%
  distinct(year, .keep_all = TRUE)

infl_ann <- exr_annual %>%
  filter(grepl("infl|cpi", Variables, ignore.case = TRUE)) %>%
  transmute(year = as.integer(Year), INF_ext = value) %>%
  distinct(year, .keep_all = TRUE)

exrinf_clean <- full_join(exr_rate, infl_ann, by = "year")

# 5) Merge all; prefer your externals when present
df <- wdi_clean %>%
  left_join(lab_clean, by = "year") %>%
  left_join(exrinf_clean, by = "year") %>%
  mutate(
    LAB_final = coalesce(LAB_FAO, LAB),
    EXR_final = coalesce(EXR_ext, EXR),
    INF_final = coalesce(INF_ext, INF),

    log_AGP = safe_log(AGP),
    log_FD  = safe_log(FD),
    log_GCF = safe_log(GCF),
    log_EXR = safe_log(EXR_final),
    log_LAB = safe_log(LAB_final),
    log_INF = safe_log_inf(INF_final)
  )

dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
write.csv(df, "data/processed/agri_finance_data_ghana.csv", row.names = FALSE)

# Basic sanity report
capture.output(
  list(
    summary_numeric = summary(df[, c("AGP","FD","GCF","INF_final","EXR_final","LAB_final")]),
    summary_logs    = summary(df[, c("log_AGP","log_FD","log_GCF","log_INF","log_EXR","log_LAB")])
  ),
  file = "outputs/tables/00_summary.txt"
)

cat("Processed -> data/processed/agri_finance_data_ghana.csv\n")