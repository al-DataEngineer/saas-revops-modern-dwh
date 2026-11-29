# CloudPulse SaaS RevOps — Modern Data Warehouse & BI Pipeline

An end-to-end **B2B SaaS Revenue Operations (RevOps) Modern Data Warehouse** built with **Python**, **DuckDB**, **dbt (Data Build Tool)**, **Power BI**, and **GitHub Actions CI/CD** following the **Medallion Architecture** (`raw` → `staging` → `intermediate` → `marts`).

---

## Architecture & Data Lineage

The pipeline ingests synthetic B2B SaaS operational datasets (accounts, subscriptions, product usage events, support tickets, and marketing spend) into DuckDB, transforms them through modular dbt SQL models with automated data quality & financial reconciliation tests, and exports analytics-ready marts for Power BI executive reporting.

![dbt Lineage](docs/dbt_lineage.png)

### Medallion Layers
- **Bronze (`raw`)**: Raw CSV ingestion via `ingestion/load_to_duckdb.py` into `data/cloudpulse_dwh.duckdb` (`raw_accounts`, `raw_subscriptions`, `raw_product_events`, `raw_support_tickets`, `raw_marketing_spend`).
- **Silver (`staging` & `intermediate`)**:
  - `staging`: Type casting, deduplication, and standardized naming (`stg_accounts`, `stg_subscriptions`, `stg_product_events`, `stg_support_tickets`, `stg_marketing_spend`).
  - `intermediate`: Business logic for MRR waterfall movements (`int_mrr_movements`) and monthly account engagement/support health (`int_account_monthly_health`).
- **Gold (`marts`)**:
  - `dim_accounts`: Enriched customer dimension table.
  - `mart_monthly_revops_kpi`: Monthly MRR waterfall (New, Expansion, Contraction, Churn, Net New MRR, ARR).
  - `mart_channel_unit_economics`: Acquisition channel CAC, LTV, LTV:CAC ratio, and payback metrics.
  - `mart_cohort_retention`: Net Dollar Retention (NDR) and Gross Logo Retention by signup cohort.
  - `mart_customer_health_watchlist`: Proactive churn-risk watchlist combining usage drop-offs and support ticket spikes.

---

## Power BI Executive Dashboard

The Power BI workbook (`bi_dashboard/cloudpulse_revops_dashboard.pbix`) provides three executive views:

### 1. RevOps Executive Overview
![RevOps Executive Overview](docs/dashboard_page1_revops.png)

### 2. Unit Economics & Channel ROI
![Unit Economics & Channel ROI](docs/dashboard_page2_unit_economics.png)

### 3. Retention & Customer Health Watchlist
![Retention & Customer Health](docs/dashboard_page3_retention_health.png)

---

## Data Quality & Financial Reconciliation

Every pull request and push to `main` is automatically validated via GitHub Actions (`.github/workflows/dbt_ci.yml`), running:
- `dbt debug --profiles-dir .`
- `dbt build --profiles-dir .` across all **12 dbt models** and **16 automated tests** (including custom financial reconciliation `assert_mrr_waterfall_reconciles.sql`).

---

## Repository Structure

```text
saas-revops-modern-dwh/
├── .github/workflows/dbt_ci.yml      # GitHub Actions CI pipeline
├── bi_dashboard/
│   └── cloudpulse_revops_dashboard.pbix
├── data/
│   ├── raw/                          # Raw CSV source files
│   └── marts_export/                 # Exported mart CSVs for BI
├── data_generator/
│   └── generate_saas_data.py         # Synthetic SaaS dataset generator
├── dbt_revops/
│   ├── models/
│   │   ├── staging/                  # 5 staging views + schema/source tests
│   │   ├── intermediate/             # 2 intermediate views
│   │   └── marts/                    # 5 mart tables
│   ├── tests/
│   │   └── assert_mrr_waterfall_reconciles.sql
│   ├── dbt_project.yml
│   └── profiles.yml
├── docs/                             # Lineage & dashboard screenshots
├── ingestion/
│   ├── load_to_duckdb.py             # Bronze ingestion script
│   └── export_marts_for_bi.py        # Gold mart CSV exporter
├── .gitignore
├── requirements.txt
└── README.md
```

---

## Quick Start (Local Dry Run)

```bash
# 1. Create and activate virtual environment
python -m venv venv
# Windows (PowerShell):
.\venv\Scripts\Activate.ps1
# Linux/macOS:
# source venv/bin/activate

# 2. Install dependencies
pip install -r requirements.txt

# 3. Load raw CSV data into DuckDB (Bronze layer)
python ingestion/load_to_duckdb.py

# 4. Run dbt debug & build (Silver & Gold layers + all tests)
cd dbt_revops
dbt debug --profiles-dir .
dbt build --profiles-dir .
```
