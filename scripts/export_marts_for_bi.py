"""Export MetroEats star-schema mart tables from DuckDB to CSV for Tableau / Power BI.

Run in Colab after `dbt run`. Save as scripts/export_marts_for_bi.py in the repo.
"""
import os
import duckdb

DB_PATH = "/content/drive/MyDrive/metroeats_m3/metroeats.duckdb"
OUT_DIR = "/content/drive/MyDrive/metroeats_m3/bi_exports"
TABLES = [
    "fct_order_items",
    "dim_customer",
    "dim_restaurant",
    "dim_menu_item",
    "dim_driver",
    "dim_date",
]

os.makedirs(OUT_DIR, exist_ok=True)
con = duckdb.connect(DB_PATH, read_only=True)

for t in TABLES:
    out = f"{OUT_DIR}/{t}.csv"
    con.execute(f"COPY (SELECT * FROM main.{t}) TO '{out}' (HEADER, DELIMITER ',')")
    n = con.execute(f"SELECT COUNT(*) FROM main.{t}").fetchone()[0]
    print(f"{t:<18} {n:>6} rows -> {out}")

# Quick checks for the dashboard
print("\norder_status values:")
print(con.sql("SELECT order_status, COUNT(*) AS n FROM main.fct_order_items GROUP BY 1 ORDER BY 2 DESC"))
print("SCD2 versions per customer (max):",
      con.execute("SELECT MAX(c) FROM (SELECT customer_id, COUNT(*) c FROM main.dim_customer GROUP BY 1)").fetchone()[0])

con.close()
