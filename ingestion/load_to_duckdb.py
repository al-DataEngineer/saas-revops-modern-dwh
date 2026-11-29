import os
import duckdb

DB_PATH = "data/cloudpulse_dwh.duckdb"
RAW_DIR = "data/raw"

TABLES = [
    "raw_accounts",
    "raw_subscriptions",
    "raw_product_events",
    "raw_support_tickets",
    "raw_marketing_spend",
]


def load_raw_to_duckdb():
    con = duckdb.connect(DB_PATH)

    # 1. Buat 4 schema Medallion Architecture
    for schema in ["raw", "staging", "intermediate", "marts"]:
        con.execute(f"CREATE SCHEMA IF NOT EXISTS {schema};")

    print(f"[INFO] Terhubung ke Data Warehouse: {DB_PATH}")
    print("-" * 58)

    # 2. Load setiap CSV ke schema raw (idempoten: aman dijalankan ulang)
    for table in TABLES:
        csv_path = os.path.join(RAW_DIR, f"{table}.csv").replace("\\", "/")
        if not os.path.exists(csv_path):
            raise FileNotFoundError(
                f"File {csv_path} tidak ditemukan. Jalankan generate_saas_data.py dulu."
            )

        con.execute(f"""
            CREATE OR REPLACE TABLE raw.{table} AS
            SELECT
                *,
                CURRENT_TIMESTAMP AS _ingested_at
            FROM read_csv_auto('{csv_path}', header=true);
        """)

        row_count = con.execute(f"SELECT COUNT(*) FROM raw.{table}").fetchone()[0]
        print(f"[BRONZE OK] raw.{table:<22} -> {row_count:>6,} baris")

    print("-" * 58)
    print("[DONE] Seluruh data mentah berhasil dimuat ke lapisan Bronze (raw).")
    con.close()


if __name__ == "__main__":
    load_raw_to_duckdb()