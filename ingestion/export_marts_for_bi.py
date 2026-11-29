import os
import duckdb

DB_PATH = "data/cloudpulse_dwh.duckdb"
EXPORT_DIR = "bi_dashboard/marts_export"
os.makedirs(EXPORT_DIR, exist_ok=True)

MARTS_TABLES = [
    "dim_accounts",
    "mart_monthly_revops_kpi",
    "mart_channel_unit_economics",
    "mart_cohort_retention",
    "mart_customer_health_watchlist",
]


def export_and_summarize():
    con = duckdb.connect(DB_PATH, read_only=True)

    print("=== 1. EXPORT GOLD MARTS UNTUK POWER BI ===")
    for tbl in MARTS_TABLES:
        out_path = os.path.join(EXPORT_DIR, f"{tbl}.csv").replace("\\", "/")
        con.execute(f"COPY marts.{tbl} TO '{out_path}' (HEADER, DELIMITER ',');")
        count = con.execute(f"SELECT COUNT(*) FROM marts.{tbl}").fetchone()[0]
        print(f"[GOLD EXPORT] {tbl:<32} -> {count:>5,} baris")

    print("\n=== 2. RINGKASAN KPI TERKINI (BULAN TERAKHIR) ===")
    latest_kpi = con.execute("""
        SELECT event_month, ending_mrr, arr, ending_active_accounts, arpu, nrr_pct, grr_pct, logo_churn_rate_pct
        FROM marts.mart_monthly_revops_kpi
        ORDER BY event_month DESC
        LIMIT 1
    """).df()
    print(latest_kpi.to_string(index=False))

    print("\n=== 3. UNIT ECONOMICS PER CHANNEL (LTV:CAC & PAYBACK) ===")
    channel_df = con.execute("""
        SELECT acquisition_channel, total_customers, channel_churn_rate_pct, cac, gross_margin_ltv, ltv_to_cac_ratio, cac_payback_months
        FROM marts.mart_channel_unit_economics
    """).df()
    print(channel_df.to_string(index=False))

    print("\n=== 4. RISIKO CHURN & POTENSI ARR YANG BISA DISELAMATKAN ===")
    risk_df = con.execute("""
        SELECT recommended_action, COUNT(*) AS accounts, ROUND(SUM(current_arr), 2) AS total_arr
        FROM marts.mart_customer_health_watchlist
        GROUP BY recommended_action
        ORDER BY total_arr DESC
    """).df()
    print(risk_df.to_string(index=False))

    con.close()
    print(f"\n[DONE] File siap diimpor ke Power BI di folder: {EXPORT_DIR}")


if __name__ == "__main__":
    export_and_summarize()