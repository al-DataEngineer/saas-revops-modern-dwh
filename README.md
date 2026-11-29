<div align="center">

# CloudPulse B2B SaaS RevOps — Modern Data Warehouse & BI Pipeline

**End-to-End Analytics Engineering Portfolio: Python · DuckDB · dbt · Power BI · GitHub Actions CI/CD**

[![dbt CI Pipeline](https://github.com/al-DataEngineer/saas-revops-modern-dwh/actions/workflows/dbt_ci.yml/badge.svg)](https://github.com/al-DataEngineer/saas-revops-modern-dwh/actions/workflows/dbt_ci.yml)
![Python](https://img.shields.io/badge/Python-3.11%2B-3776AB?logo=python&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-OLAP%20DWH-FFF000?logo=duckdb&logoColor=black)
![dbt](https://img.shields.io/badge/dbt-Core-FF694B?logo=dbt&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-Executive%20Dashboard-F2C811?logo=powerbi&logoColor=black)

*Transforming fragmented B2B SaaS operational data into reconciled financial KPIs, unit economics, cohort retention, and proactive churn-risk intelligence.*

</div>

---

## Executive Summary

High-growth B2B SaaS companies often struggle with disconnected revenue, product usage, marketing spend, and customer support data—leading to conflicting ARR/MRR numbers between Finance, Sales, and Customer Success.

**CloudPulse SaaS RevOps DWH** solves this by implementing a production-style **Modern Data Stack** using the **Medallion Architecture (`raw` → `staging` → `intermediate` → `marts`)**. Every pipeline run is validated by **16 automated data quality and financial reconciliation tests** in **dbt**, enforced via **GitHub Actions CI/CD**, and surfaced through a 3-page **Power BI Executive Dashboard**.

### Key Business & Engineering Outcomes
- **100% Reconciled MRR Waterfall**: Custom dbt singular test ([`assert_mrr_waterfall_reconciles.sql`](dbt_revops/tests/assert_mrr_waterfall_reconciles.sql)) guarantees that `Starting MRR + New + Expansion - Contraction - Churn = Ending MRR` reconciles within `±$0.01` every month.
- **Unified SaaS North Star Metrics**: Automated calculation of **ARR**, **Net Dollar Retention (NDR)**, **Gross Logo Retention**, **CAC**, **LTV:CAC Ratio**, and **CAC Payback Period** by acquisition channel.
- **Proactive Churn Prevention**: Actionable **Customer Health Watchlist** combining seat utilization, feature adoption, and support SLA breaches into prioritized playbooks (`P1 - Immediate Executive Save`, `P2 - CSM Intervention`, `Upsell Candidate`).
- **Zero-Touch CI/CD**: Every push and pull request runs `load_to_duckdb.py`, `dbt debug`, and `dbt build` on an isolated Linux runner.

---

## Architecture & Data Lineage

```mermaid
flowchart LR
    A["Operational Sources<br/>(5 Raw CSVs)"] -->|"Python Ingestion<br/>(load_to_duckdb.py)"| B["Bronze: raw<br/>(DuckDB Tables)"]
    B -->|"dbt Views<br/>(Type Cast & Clean)"| C["Silver: staging<br/>(5 Views + 15 Tests)"]
    C -->|"dbt Views<br/>(MRR & Health Logic)"| D["Silver: intermediate<br/>(2 Views)"]
    D -->|"dbt Tables<br/>(Analytics Marts)"| E["Gold: marts<br/>(5 Tables + Reconciliation Test)"]
    E -->|"export_marts_for_bi.py"| F["Power BI<br/>(3-Page Executive Report)"]
    E -->|"Automated Runner"| G["GitHub Actions CI<br/>(dbt_ci.yml)"]
```

### dbt Lineage Graph
![Grafik Silsilah dbt](docs/dbt_lineage.png)

---

## Data Warehouse Model Catalog

| Layer | Model / Asset | Materialization | Business Purpose |
| :--- | :--- | :---: | :--- |
| **Bronze (`raw`)** | `raw_accounts`, `raw_subscriptions`, `raw_product_events`, `raw_support_tickets`, `raw_marketing_spend` | Table | Idempotent raw CSV ingestion with `_ingested_at` audit timestamp. |
| **Silver (`staging`)** | `stg_accounts`, `stg_subscriptions`, `stg_product_events`, `stg_support_tickets`, `stg_marketing_spend` | View | Standardized schemas, type casting, and 15 schema/uniqueness/accepted-values tests. |
| **Silver (`intermediate`)** | `int_mrr_movements` | View | Classifies subscription events into New, Expansion, Contraction, Renewal, and Churn MRR. |
| **Silver (`intermediate`)** | `int_account_monthly_health` | View | Aggregates monthly seat utilization, feature adoption, and support SLA breaches per account. |
| **Gold (`marts`)** | `dim_accounts` | Table | Master customer dimension enriched with current plan, MRR/ARR, tenure, and latest health score. |
| **Gold (`marts`)** | `mart_monthly_revops_kpi` | Table | Executive MRR waterfall (`Starting`, `New`, `Expansion`, `Contraction`, `Churned`, `Ending MRR`, `ARR`). |
| **Gold (`marts`)** | `mart_channel_unit_economics` | Table | Channel-level CAC, LTV, LTV:CAC ratio, and payback efficiency across Paid Ads, Organic, Outbound, and Partner. |
| **Gold (`marts`)** | `mart_cohort_retention` | Table | Monthly signup cohort tracking for Net Dollar Retention (NDR) and Gross Logo Retention. |
| **Gold (`marts`)** | `mart_customer_health_watchlist` | Table | Prioritized account action list (`P1`–`P3` save plays & upsell candidates) for Customer Success. |

---

## Power BI Executive Dashboard

The interactive Power BI report ([`cloudpulse_revops_dashboard.pbix`](bi_dashboard/cloudpulse_revops_dashboard.pbix)) is designed for C-Suite, RevOps, Finance, and Customer Success stakeholders:

### 1. RevOps Executive Overview
Tracks ARR/MRR growth trajectory, monthly MRR waterfall movements (New vs. Expansion vs. Churn), and revenue mix by plan tier.
![RevOps Executive Overview](docs/dashboard_page1_revops.png)

### 2. Unit Economics & Acquisition Channel ROI
Compares marketing spend efficiency across channels using CAC, LTV, LTV:CAC ratios, and customer acquisition volume.
![Unit Economics & Channel ROI](docs/dashboard_page2_unit_economics.png)

### 3. Cohort Retention & Customer Health Watchlist
Visualizes Net Dollar Retention (NDR) across cohorts alongside an actionable churn-risk watchlist ranked by ARR at risk and health score.
![Retention & Customer Health](docs/dashboard_page3_retention_health.png)

---

## Automated Testing & CI/CD

The GitHub Actions workflow ([`.github/workflows/dbt_ci.yml`](.github/workflows/dbt_ci.yml)) automatically validates the entire pipeline on every `push` and `pull_request`:
1. Installs Python dependencies from `requirements.txt`.
2. Builds the DuckDB Bronze layer (`python ingestion/load_to_duckdb.py`).
3. Verifies dbt profile connectivity (`dbt debug --profiles-dir .`).
4. Executes all **12 dbt models** and **16 automated tests** (`dbt build --profiles-dir .`), including financial MRR waterfall reconciliation.

---

## Repository Structure

```text
saas-revops-modern-dwh/
├── .github/workflows/dbt_ci.yml         # Automated GitHub Actions CI pipeline
├── bi_dashboard/
│   ├── cloudpulse_revops_dashboard.pbix # 3-page Power BI executive workbook
│   └── marts_export/                    # Exported Gold mart CSVs for Power BI
├── data/
│   └── raw/                             # Operational SaaS CSV datasets
├── data_generator/
│   └── generate_saas_data.py            # Synthetic B2B SaaS data generator
├── dbt_revops/
│   ├── models/
│   │   ├── staging/                     # 5 staging views + source & schema tests
│   │   ├── intermediate/                # 2 business-logic views
│   │   └── marts/                       # 5 analytics-ready Gold mart tables
│   ├── tests/
│   │   └── assert_mrr_waterfall_reconciles.sql
│   ├── dbt_project.yml
│   └── profiles.yml                     # Relative DuckDB path for local & CI parity
├── docs/                                # dbt lineage & dashboard screenshots
├── ingestion/
│   ├── load_to_duckdb.py                # Bronze ingestion script
│   └── export_marts_for_bi.py           # Gold mart exporter for Power BI
├── .gitignore
├── requirements.txt
└── README.md
```

---

## Quick Start (Run Locally)

```bash
# 1. Clone the repository
git clone https://github.com/al-DataEngineer/saas-revops-modern-dwh.git
cd saas-revops-modern-dwh

# 2. Create & activate virtual environment
python -m venv venv
# Windows (PowerShell):
.\venv\Scripts\Activate.ps1
# Linux / macOS:
# source venv/bin/activate

# 3. Install dependencies
pip install -r requirements.txt

# 4. Ingest raw data into DuckDB (Bronze layer)
python ingestion/load_to_duckdb.py

# 5. Build & test all dbt models (Silver & Gold layers)
cd dbt_revops
dbt debug --profiles-dir .
dbt build --profiles-dir .
```
