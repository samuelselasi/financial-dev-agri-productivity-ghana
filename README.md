# Financial Development and Agricultural Productivity in Ghana  
**An Empirical Analysis Using the ARDL Bounds Testing Approach**

---

## Project Overview
This repository contains the full data processing and econometric analysis pipeline for the study **“The Effect of Financial Development on Agricultural Productivity in Ghana.”**  
The analysis investigates both the short-run and long-run relationships between financial development indicators and agricultural output using the **Autoregressive Distributed Lag (ARDL) Bounds Testing** methodology.

The entire workflow—from raw data acquisition to model estimation and diagnostics—is automated and reproducible through R scripts.

---

## Background
Agriculture remains a major pillar of Ghana’s economy, serving as a primary source of livelihood and a driver of growth.  
Financial development, through improved access to credit, efficient intermediation, and capital formation, can significantly influence agricultural productivity.  

This study aims to empirically examine:
1. The short-run and long-run effects of financial development on agricultural output.  
2. The direction of causality between financial development and agricultural productivity.  
3. The stability and robustness of the dynamic relationship between financial and agricultural sectors.

---

## Data Description
| Source | Variables | Code / Indicator |
|---------|------------|------------------|
| **World Bank (WDI)** | Agricultural Value Added (constant 2015 USD) | `NV.AGR.TOTL.KD` |
| | Domestic Credit to Private Sector (% of GDP) | `FS.AST.PRVT.GD.ZS` |
| | Gross Capital Formation (% of GDP) | `NE.GDI.TOTL.ZS` |
| | Inflation (Consumer Prices, annual %) | `FP.CPI.TOTL.ZG` |
| | Official Exchange Rate (LCU per USD) | `PA.NUS.FCRF` |
| | Employment in Agriculture (% of total) | `SL.AGR.EMPL.ZS` |
| **FAOSTAT** | Agricultural Labour Force Share (%) | from `agri_labour.csv` |
| **Bank of Ghana / IMF / Custom** | Exchange Rate & Inflation (monthly averages) | from `exr_inflation.csv` |

All datasets are merged, cleaned, and transformed under `/data/processed/agri_finance_data_ghana.csv`.

---

## Software Stack
| Component | Tool / Library |
|------------|----------------|
| **Language** | R (≥ 4.4.0) |
| **Core Packages** | `tidyverse`, `WDI`, `lmtest`, `urca`, `tseries`, `ARDL`, `strucchange`, `stargazer`, `ggplot2` |
| **Diagnostics & Stability Tests** | `lmtest`, `strucchange`, `sandwich` |
| **Visualization** | `ggplot2`, `scales` |
| **Reporting** | Automated `.txt` tables and `.png` figures |

---

## Reproducibility Instructions

### 1. Clone the Repository
```bash
git clone https://github.com/samuelselasi/financial-dev-agri-productivity-ghana.git
cd financial-dev-agri-productivity-ghana
```

### 2. Prepare Raw Data
Ensure the following files exist under `data/raw/`:
```
data/raw/agri_labour.csv
data/raw/exr_inflation.csv
```
These files are user-supplied (FAOSTAT and Ghana macro data).

### 3. Run the Full Pipeline
From VS Code or terminal:
```bash
Rscript scripts/run_all.R
```

This will:
1. Install dependencies  
2. Download WDI indicators  
3. Merge and preprocess all data  
4. Conduct unit-root, ARDL, bounds, ECM, and diagnostic tests  
5. Generate all tables and figures

---

## Project Structure

```
financial-dev-agri-productivity-ghana/
├─ data/
│  ├─ raw/                # Input datasets (FAOSTAT, EXR/INF, WDI)
│  └─ processed/          # Merged & transformed dataset
│
├─ outputs/
│  ├─ tables/             # All statistical outputs in .txt
│  └─ figures/            # Graphical outputs in .png
│
├─ scripts/
│  ├─ 00_setup.R          # Package installation + folder setup
│  ├─ 01_fetch_wdi.R      # Download WDI indicators
│  ├─ 02_merge_clean.R    # Merge, clean, and log-transform data
│  ├─ 03_ardl_pipeline.R  # Run ARDL, ECM, diagnostics, and plots
│  └─ run_all.R           # Master script for full pipeline
│
└─ README.md              # Documentation
```

---

## Outputs

| File | Description |
|------|--------------|
| `00_summary.txt` | Descriptive statistics of raw and log-transformed data |
| `01_unit_root_tests.txt` | ADF & PP stationarity results |
| `02_auto_ardl_selection.txt` | Model order selection results (AIC/BIC) |
| `03_ardl_summary.txt` | Full ARDL model summary |
| `04_bounds_test.txt` | Bounds test results (cointegration check) |
| `05_longrun_shortrun.txt` | Long-run equation & short-run multipliers |
| `06_ecm_summary.txt` | Error Correction Model |
| `07_diagnostics.txt` | Serial correlation, heteroskedasticity, normality tests |
| `08_granger.txt` | Granger causality between FD and AGP |
| `cusum.png`, `cusumsq.png` | Stability plots (recursive residuals) |
| `series_log_AGP.png`, `series_log_FD.png` | Time-series visualizations |

---

## Methodological Framework
The model follows the ARDL bounds testing approach by **Pesaran, Shin, and Smith (2001)**.  
Mathematically:

\[
\Delta \ln(AGP_t) = \alpha_0 + \sum_{i=1}^{p-1}\beta_i \Delta \ln(AGP_{t-i})
+ \sum_{j=0}^{q_1-1}\theta_j \Delta \ln(FD_{t-j}) + ... + \phi_1 \ln(AGP_{t-1}) + \phi_2 \ln(FD_{t-1}) + ... + \varepsilon_t
\]

Where:
- \( \Delta \) is the first-difference operator,
- \( AGP \) is agricultural productivity,
- \( FD \) is financial development,
- Other control variables include \( GCF, INF, EXR, LAB \),
- \( \phi_i \) capture the long-run relationships.

---

## Interpretation Guide
- **Bounds Test (File 04)** → Determines cointegration. F-stat > upper bound ⇒ long-run relationship.  
- **Long-Run Coefficients (File 05)** → Show magnitude and direction of long-run elasticities.  
- **ECM (File 06)** → Adjustment speed; significant negative coefficient indicates convergence to equilibrium.  
- **Diagnostics (File 07)** → Validates model assumptions.  
- **Granger (File 08)** → Direction of causality between FD ↔ AGP.  
- **CUSUM / CUSUMSQ (Figures)** → Checks structural stability of coefficients.

---

## License
This project is released under the **MIT License**.  
You may use, modify, and distribute it for research and educational purposes with proper attribution.

---

## Keywords
`ARDL` · `Bounds Testing` · `Cointegration` · `Financial Development` · `Agricultural Productivity` · `Ghana` · `Time Series Analysis` · `ECM` · `Granger Causality`

---

### Status: Completed and Verified (October 2025)
All scripts tested successfully on Windows 11 + VS Code + R 4.4.2.