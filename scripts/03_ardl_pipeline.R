# scripts/03_ardl_pipeline.R
suppressPackageStartupMessages({
  library(tidyverse)
  library(urca)
  library(tseries)
  library(lmtest)
  library(ARDL)
  library(stargazer)
  library(strucchange)
})

# ---------- Load processed data ----------
df <- read.csv("data/processed/agri_finance_data_ghana.csv") %>%
  arrange(year) %>%
  select(year, log_AGP, log_FD, log_GCF, log_INF, log_EXR, log_LAB) %>%
  na.omit()

dir.create("outputs/tables", showWarnings = FALSE, recursive = TRUE)
dir.create("outputs/figures", showWarnings = FALSE, recursive = TRUE)

# ---------- Unit-root tests (ADF & PP) ----------
# Helper with explicit options for ADF (ur.df) and PP (ur.pp)
u_test <- function(x, df_type = c("none","drift","trend")[3], pp_model = c("constant","trend")[2]) {
  list(
    adf = ur.df(x, type = df_type, selectlags = "AIC"),
    pp  = ur.pp(x, type = "Z-tau", model = pp_model)
  )
}

# Levels: trend (annual macro often needs trend)
lvl <- list(
  log_AGP = u_test(df$log_AGP, df_type = "trend", pp_model = "trend"),
  log_FD  = u_test(df$log_FD,  df_type = "trend", pp_model = "trend"),
  log_GCF = u_test(df$log_GCF, df_type = "trend", pp_model = "trend"),
  log_INF = u_test(df$log_INF, df_type = "trend", pp_model = "trend"),
  log_EXR = u_test(df$log_EXR, df_type = "trend", pp_model = "trend"),
  log_LAB = u_test(df$log_LAB, df_type = "trend", pp_model = "trend")
)

# First differences: drift for ADF, constant for PP
d <- function(v) diff(v)
dfd <- df[-1, ]
diff_list <- list(
  d_log_AGP = u_test(d(df$log_AGP), df_type = "drift", pp_model = "constant"),
  d_log_FD  = u_test(d(df$log_FD),  df_type = "drift", pp_model = "constant"),
  d_log_GCF = u_test(d(df$log_GCF), df_type = "drift", pp_model = "constant"),
  d_log_INF = u_test(d(df$log_INF), df_type = "drift", pp_model = "constant"),
  d_log_EXR = u_test(d(df$log_EXR), df_type = "drift", pp_model = "constant"),
  d_log_LAB = u_test(d(df$log_LAB), df_type = "drift", pp_model = "constant")
)

sink("outputs/tables/01_unit_root_tests.txt")
cat("=== LEVELS (ADF/PP) ===\n")
for (nm in names(lvl)) { cat("\n--", nm, "--\n"); print(summary(lvl[[nm]]$adf)); print(summary(lvl[[nm]]$pp)) }
cat("\n\n=== FIRST DIFFS (ADF/PP) ===\n")
for (nm in names(diff_list)) { cat("\n--", nm, "--\n"); print(summary(diff_list[[nm]]$adf)); print(summary(diff_list[[nm]]$pp)) }
sink()

# ---------- ARDL selection + estimation ----------
form <- log_AGP ~ log_FD + log_GCF + log_INF + log_EXR + log_LAB
k <- length(attr(terms(form), "term.labels"))

safe_auto <- function(form, data, sel = "AIC", max_order = 3) {
  out <- try(auto_ardl(form, data = data, max_order = max_order, selection = sel), silent = TRUE)
  if (inherits(out, "try-error")) NULL else out
}

order_vec <- NULL
note <- NULL

a1 <- safe_auto(form, df, "AIC", 3)
if (!is.null(a1)) {
  order_vec <- a1$order
  note <- "auto AIC"
  capture.output(a1, file = "outputs/tables/02_auto_ardl_selection.txt")
}

if (is.null(order_vec) || length(order_vec) != (1 + k)) {
  a2 <- safe_auto(form, df, "BIC", 2)
  if (!is.null(a2)) {
    order_vec <- a2$order
    note <- "auto BIC"
    capture.output(a2, file = "outputs/tables/02_auto_ardl_selection.txt")
  }
}

if (is.null(order_vec) || length(order_vec) != (1 + k)) {
  order_vec <- c(1, rep(1, k))
  note <- "manual default c(1,1,1,1,1,1)"
}

model <- try(ardl(form, data = df, order = order_vec), silent = TRUE)
if (inherits(model, "try-error")) {
  # Drop EXR if needed (often collinearity/small sample)
  form <- update(form, . ~ . - log_EXR)
  k <- length(attr(terms(form), "term.labels"))
  order_vec <- c(1, rep(1, k))
  note <- paste0(note, " | fallback drop EXR")
  model <- ardl(form, data = df, order = order_vec)
}

sink("outputs/tables/03_ardl_summary.txt")
cat("Order:", paste(order_vec, collapse = ", "), "\nNote:", note, "\n\n")
print(summary(model))
sink()

# ---------- Bounds test + long/short run + ECM ----------
# Bounds test (Pesaran case 3: intercept + trend)
btest <- bounds_f_test(model, case = 3)
sink("outputs/tables/04_bounds_test.txt"); print(btest); sink()

# Long-run cointegrating vector (requires case)
lr_vec <- try(coint_eq(model, case = 3), silent = TRUE)

# Short-run & long-run multipliers (ARDL::multipliers)
m_sr <- try(multipliers(model, type = "sr"), silent = TRUE)  # impact multipliers
m_lr <- try(multipliers(model, type = "lr"), silent = TRUE)  # total long-run multipliers

sink("outputs/tables/05_longrun_shortrun.txt")
cat("=== Long-run (cointegrating vector) ===\n"); print(lr_vec)
cat("\n=== Multipliers: Short-run (impact) ===\n"); print(m_sr)
cat("\n=== Multipliers: Long-run (total) ===\n");  print(m_lr)
sink()

# ECM (may fail if no cointegration)
ecm_m <- try(ecm(model), silent = TRUE)
sink("outputs/tables/06_ecm_summary.txt"); print(summary(ecm_m)); sink()

# ---------- Diagnostics ----------
# Convert to plain lm so tests are robust
fit_lm <- try(to_lm(model, fix_names = TRUE), silent = TRUE)

bg <- try(bgtest(fit_lm, order = 2), silent = TRUE)                  # serial correlation
bp <- try(bptest(fit_lm), silent = TRUE)                              # heteroskedasticity
jb <- try(jarque.bera.test(residuals(fit_lm)), silent = TRUE)         # normality

sink("outputs/tables/07_diagnostics.txt")
cat("Breusch-Godfrey AR(2):\n"); print(bg)
cat("\nBreusch-Pagan:\n"); print(bp)
cat("\nJarque-Bera:\n"); print(jb)
sink()

# ---------- Stability: CUSUM / CUSUMSQ ----------
# Rebuild a valid data.frame for strucchange::efp using the plain lm
ok <- TRUE
dat <- NULL

mf_try <- try(stats::model.frame(fit_lm), silent = TRUE)
if (!inherits(mf_try, "try-error") && is.data.frame(mf_try)) dat <- mf_try

if (is.null(dat) || !is.data.frame(dat) || ncol(dat) < 2) {
  X_try <- try(stats::model.matrix(fit_lm), silent = TRUE)
  y_try <- try(fit_lm$y, silent = TRUE)
  if (!inherits(X_try, "try-error") && is.matrix(X_try) &&
      !inherits(y_try, "try-error") && is.numeric(y_try)) {
    Xdf <- as.data.frame(X_try)
    if ("(Intercept)" %in% names(Xdf)) Xdf <- Xdf[, setdiff(names(Xdf), "(Intercept)"), drop = FALSE]
    dat <- cbind.data.frame(y = as.numeric(y_try), Xdf, check.names = FALSE)
  }
}

if (is.null(dat) || !is.data.frame(dat) || ncol(dat) < 2) {
  cat("\nNOTE: Skipping CUSUM/CUSUMSQ; could not reconstruct design matrix.\n",
      file = "outputs/tables/07_diagnostics.txt", append = TRUE)
} else {
  colnames(dat) <- make.names(colnames(dat), unique = TRUE)
  fml_stab <- reformulate(termlabels = colnames(dat)[-1], response = colnames(dat)[1])

  rec1 <- strucchange::efp(fml_stab, data = dat, type = "Rec-CUSUM")  # CUSUM (recursive)
  png("outputs/figures/cusum.png", width = 900, height = 600)
  plot(rec1, main = "CUSUM (recursive residuals)")
  dev.off()

  rec2 <- strucchange::efp(fml_stab, data = dat, type = "OLS-CUSUM")  # CUSUM of squares proxy
  png("outputs/figures/cusumsq.png", width = 900, height = 600)
  plot(rec2, main = "CUSUMSQ (recursive residuals)")
  dev.off()
}

# ---------- Granger causality ----------
g1 <- grangertest(log_AGP ~ log_FD, order = 2, data = df)
g2 <- grangertest(log_FD  ~ log_AGP, order = 2, data = df)
sink("outputs/tables/08_granger.txt"); cat("FD → AGP?\n"); print(g1); cat("\nAGP → FD?\n"); print(g2); sink()

# ---------- Quick series plots ----------
p1 <- ggplot(df, aes(year, log_AGP)) + geom_line() + labs(title = "Log AGP (Ghana)", x = "Year", y = "log(AGP)")
p2 <- ggplot(df, aes(year, log_FD))  + geom_line() + labs(title = "Log FD (Ghana)",  x = "Year", y = "log(FD)")
ggsave("outputs/figures/series_log_AGP.png", p1, width = 9, height = 5)
ggsave("outputs/figures/series_log_FD.png",  p2, width = 9, height = 5)

cat("ARDL pipeline complete. See outputs/tables & outputs/figures\n")