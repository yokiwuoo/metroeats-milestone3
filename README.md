# MetroEats Analytics Pipeline (dbt + DuckDB + Tableau)

ALY 6600 Final Project, Milestones 1–4.

This is an end-to-end analytics pipeline for **MetroEats**, a food-delivery marketplace. Five raw CSV extracts are profiled, loaded into DuckDB, transformed with dbt into a Kimball star schema, tested, and served to a Tableau dashboard that answers revenue, partner and customer-loyalty questions.

> **Dashboard:** [MetroEats Marketplace Performance on Tableau Public](https://public.tableau.com/app/profile/lizhi.wu/viz/6600final/MetroEatsDashboard)  

---

## 1. Project overview

| | |
|---|---|
| **Business process** | Order line-item fulfillment and revenue on the MetroEats marketplace |
| **Business questions** | (1) Is net revenue growing, once data-quality outliers are removed? (2) Which cuisines and restaurant partners drive the most commission revenue? (3) How does customer value differ by loyalty tier and location? |
| **Stack** | Google Colab · DuckDB · dbt-core + dbt-duckdb (dbt 1.12) · Tableau Public |
| **Output** | 1 fact table, 5 dimensions, 1 SCD Type 2 snapshot, 21 dbt tests (20 pass + 1 data-quality warning), 3 analytical window queries, 1 dashboard |

## 2. Data sources

Five CSVs in `data/`, loaded into the `raw` schema of `metroeats.duckdb`:

| File | Rows | Description |
|---|---|---|
| `fp_orders.csv` | 5,011 | Order line items, with denormalized customer, restaurant and item attributes, price, quantity, discount, tip, payment method and status |
| `fp_customers.csv` | 200 | Customer master: contact info, location, loyalty tier, signup date |
| `fp_restaurants.csv` | 42 | Restaurant partners: cuisine, location, commission rate, active flag |
| `fp_menu_items.csv` | 150 | Menu catalog: item, category, base price |
| `fp_drivers.csv` | 30 | Couriers: vehicle type, region, hire date, status |

Profiling in Milestone 1 found inconsistent casing (cities, cuisines, categories), nulls in categorical fields (cuisine, item category, payment method, status), and numeric edge cases in quantity and line totals. The staging layer handles each of these (see section 5).

## 3. Repository structure

```
metroeats_m3/
├── data/                         # raw CSV extracts
├── models/
│   ├── staging/                  # stg_* views + sources + staging tests (staging.yml)
│   ├── intermediate/             # int_order_item_metrics view
│   └── marts/                    # dim_* and fct_order_items tables + tests (marts.yml)
├── snapshots/snap_customers.sql  # SCD Type 2 on customer location and loyalty tier
├── tests/assert_valid_order_item_metrics.sql   # singular data test
├── queries/window_query_{1,2,3}.sql            # analytical SQL over the star schema
├── submissions/                  # Milestone 3 DDL and write-up
├── notebooks/metroeats_pipeline.ipynb          # Colab notebook that runs everything
├── dag_lineage.png               # dbt lineage graph
├── dbt_project.yml
└── profiles.yml                  # DuckDB connection (local file, no credentials)
```

## 4. Dimensional model

**Grain:** one row per order line item (`fct_order_items.order_item_key`).

```mermaid
erDiagram
    fct_order_items }o--|| dim_customer   : customer_key
    fct_order_items }o--|| dim_restaurant : restaurant_key
    fct_order_items }o--|| dim_menu_item  : menu_item_key
    fct_order_items }o--|| dim_driver     : driver_key
    fct_order_items }o--|| dim_date       : date_key
```

| Table | Key | Contents |
|---|---|---|
| `fct_order_items` | `order_item_key` | FKs to all five dimensions. Degenerate dimensions: `order_id`, `order_status`, `payment_method`, `item_category_final`. Flag: `is_quantity_outlier`. Measures: `quantity`, `unit_price`, `line_total`, `discount_amount`, `tip_amount` (order-level value repeated on each line; do not SUM), `tip_amount_allocated` (tip ÷ lines in the order; safe to SUM), `net_item_revenue` (= `line_total − discount_amount`) |
| `dim_customer` | `customer_key` | Customer attributes plus SCD2 columns `effective_date`, `expiration_date`, `is_current` |
| `dim_restaurant` | `restaurant_key` | Name, cuisine, city/state, `commission_rate`, `is_active` |
| `dim_menu_item` | `menu_item_key` | Item name, category, base price |
| `dim_driver` | `driver_key` | Vehicle type, region, hire date, status |
| `dim_date` | `date_key` (YYYYMMDD) | Calendar year, quarter, month, day of week, `is_weekend`; generated over the full order date range |

**Why line-item grain:** orders contain multiple items with different categories, quantities and discounts. Line-item grain keeps that detail. Order-level metrics use `COUNT(DISTINCT order_id)` or an order-level CTE.

**Why degenerate dimensions:** `order_id`, `order_status` and `payment_method` are transaction-level attributes with no descriptive attributes of their own, so a separate dimension would add a join without adding information.

## 5. dbt pipeline and DAG

![dbt DAG](dag_lineage.png)

```
raw.* (5 sources)
  └─ staging (views): stg_orders, stg_customers, stg_restaurants, stg_menu_items, stg_drivers
       ├─ snapshot: snap_customers  (from stg_customers)
       └─ intermediate (view): int_order_item_metrics  (stg_orders ⟕ stg_menu_items)
            └─ marts (tables): dim_customer (from snap_customers), dim_restaurant,
                               dim_menu_item, dim_driver, dim_date, fct_order_items
```

| Layer | Materialization | What it does |
|---|---|---|
| **Staging** | view | Type casting; trims whitespace; standardizes casing (upper case for state/status/payment, title case for city/cuisine/category); fills null categoricals with `UNKNOWN` / `General` / `Uncategorized`; fills null discount and tip with 0; drops rows missing a business key |
| **Intermediate** | view | Joins orders to the menu catalog, resolves `item_category_final`, computes `net_item_revenue` |
| **Snapshot** | snapshot table (`snapshots` schema) | `check` strategy on `customer_city`, `customer_state`, `customer_zip`, `loyalty_tier`; `invalidate_hard_deletes=True` |
| **Marts** | table | Surrogate keys, deduplicated dimensions, generated date spine, fact table with point-in-time customer lookup |

### SCD decisions

| Dimension | Type | Rationale |
|---|---|---|
| `dim_customer` | **Type 2** (via `snap_customers`) | Loyalty tier and location change over time. Revenue by tier or region should reflect the customer's attributes **at the time of the order**, not today's. The fact table joins on `order_date >= effective_date AND order_date < expiration_date`, and falls back to the current row. The first version's `effective_date` is set to `1900-01-01` so that orders placed before the first snapshot still match a version. |
| `dim_restaurant` | Type 1, deduplicated | One clean row per restaurant (`ROW_NUMBER()` by `restaurant_id`, preferring active rows) prevents join fan-out. |
| `dim_menu_item` | Type 1 | Catalog attributes; the transaction price is captured on the fact as `unit_price`. |
| `dim_driver` | Type 1 | Operational attributes; history not required for current questions. |
| `dim_date` | Static | Generated calendar. |

### DuckDB-specific adjustments

- Removed trailing semicolons from models and tests (dbt wraps model SQL in DDL).
- Replaced `INITCAP` with `UPPER(LEFT(...)) || LOWER(SUBSTRING(...))`.
- Run staging views before `dbt snapshot`, because the snapshot reads `stg_customers`.
- The project folder and DuckDB file are stored on Google Drive so they persist across Colab sessions.

## 6. Testing strategy

**21 data tests:** `dbt test` → `PASS=20 WARN=1 ERROR=0`. The warning is expected and is explained in *Data-quality findings* below.

| Layer | Tests | Purpose |
|---|---|---|
| Staging (9) | `unique` + `not_null` on `customer_id`, `item_id` (menu), `driver_id`; `not_null` on `order_id`, `item_id` (orders), `restaurant_id` | Business keys are present and unique before modeling |
| Marts – keys (6) | `unique` + `not_null` on `dim_customer.customer_key`, `dim_restaurant.restaurant_key`, `fct_order_items.order_item_key` | Surrogate keys are unique, so joins cannot fan out and inflate revenue |
| Marts – integrity (3) | `not_null` + `relationships` on `fct_order_items.customer_key`; `relationships` on `restaurant_key` | No orphaned fact rows; every line item maps to a customer version and a restaurant |
| Marts – SCD (1) | `accepted_values` `is_current ∈ {'Y','N'}` | Guarantees a clean filter value for BI "current customer" rollups |
| Singular (1) | `tests/assert_valid_order_item_metrics.sql` | No `quantity <= 0` and no negative `line_total` in the fact |
| Singular, `severity: warn` (1) | `tests/warn_quantity_outliers.sql` | Flags rows where `is_quantity_outlier` is true. It currently returns **62 rows**, so new bad extracts are surfaced without blocking the build |

Note that a `relationships` test ignores null keys, so `restaurant_key` (which has no `not_null`) could still be null without failing. See the limitations below.

### Data-quality findings (Milestone 4)

These two issues came to light while the dashboard was being built. Both were fixed in the pipeline itself, not just patched in the BI layer:

| Finding | Evidence | Business impact if ignored | Fix |
|---|---|---|---|
| **Sentinel quantity `99`** | 62 line items have `quantity = 99`, 55 of them on delivered orders; every other line has 1–3 | Those 55 rows (about 1% of delivered lines) carried **$74.9k of $156.6k (48%)** of delivered net revenue. Left in, they inflate AOV from **$35.7 to $68.0**, create fake "peak months" (May, Aug, Oct), and make Dessert look like the top category | `is_quantity_outlier` flag in `int_order_item_metrics`, plus a warn-level test. The dashboard excludes flagged rows by default |
| **Order-level tip at line grain** | In all 1,579 multi-item orders, `tip_amount` is identical on every line | `SUM(tip_amount)` reports **$11.2k** of tips on delivered orders when the true total is **$5.8k**, nearly double | `tip_amount_allocated` = tip ÷ number of lines in the order, so it can be summed safely at line grain |

The existing singular test only checks `quantity <= 0`, so it could not catch the second kind of bad value, a value that is too large. That gap is why the warn test was added.

## 7. Dashboard

Built in **Tableau Public** on the six mart tables, exported from DuckDB as one CSV per table (`scripts/export_marts_for_bi.py`). The tables are linked in Tableau's data model with **Relationships**, not flattened joins: `fct_order_items` sits in the center and is related to each dimension on its surrogate key. This keeps every view querying the star schema rather than the raw tables.

**Live dashboard:** <https://public.tableau.com/app/profile/lizhi.wu/viz/6600final/MetroEatsDashboard>

| View (worksheet) | Business question | Contents | Key finding |
|---|---|---|---|
| **KPI** | How is the marketplace doing overall? | Net revenue, delivered orders, AOV, cancellation rate, tips, inactive-partner revenue share | $81,751 clean net revenue across 2,291 orders; AOV $35.68; 11.4% of orders cancelled |
| **Revenue Trend** | Is revenue growing? | Monthly raw vs. clean net revenue (Jan 2024 – Jan 2025; Feb 2025 is a partial month and is excluded) | Clean revenue is flat at roughly $5.4k–7.2k per month. The apparent peaks in May, Aug and Oct come only from the `quantity = 99` rows |
| **Cuisine Commission** | Which cuisines earn MetroEats the most commission? | Commission revenue (`net_item_revenue × commission_rate`) by cuisine | Thai leads ($1,456) and Vegan trails ($944). The spread is driven more by commission rate than by sales volume |
| **Top Restaurants** | Which partners matter most, and are they still active? | Top 10 restaurants by clean net revenue, coloured by `is_active` | The 11 inactive partners still account for 26.1% of clean revenue, which is a win-back opportunity |
| **Loyalty Tier Value** | Does loyalty tier change customer value? | Revenue per customer and orders per customer by `loyalty_tier` | The tiers barely differ ($398–423 per customer, 11.2–11.6 orders), so the loyalty program is not visibly lifting spend or frequency |
| **Revenue by State** | Where does revenue come from? | Filled map of clean net revenue by `customer_state` | TX is the largest market (~$15.8k), followed by WA and IL |

**Interactive filters (dimension attributes):** `restaurant_cuisine` (from `dim_restaurant`) and `loyalty_tier` (from `dim_customer`), applied to all worksheets.

**Revenue definition:** `Clean Net Revenue` counts only `order_status = 'DELIVERED'` rows that are not flagged by `is_quantity_outlier`. The trend view plots raw and clean revenue side by side. Tips use `SUM(tip_amount_allocated)`.

*Note: the analytical queries in `queries/` were written in M3, before the outlier flag existed, so they still include flagged rows.*

![MetroEats dashboard](dashboard_screenshot.png)

## 8. Setup: run it yourself

**Prerequisites:** a Google account for Colab. Nothing to install locally. The steps below work in any Python 3 environment; only the paths change.

1. **Clone the repository and point dbt at a local DuckDB file:**
   ```python
   !git clone https://github.com/yokiwuoo/metroeats-milestone3.git /content/metroeats
   %cd /content/metroeats

   import re
   p = open("profiles.yml").read()
   p = re.sub(r"path:.*", "path: /content/metroeats/metroeats.duckdb", p)
   open("profiles.yml", "w").write(p)
   ```
   `profiles.yml` defines a DuckDB target with schema `main` and no credentials. The database file is created on first run.
2. **Load the raw data** into the `raw` schema:
   ```python
   import duckdb
   base = "/content/metroeats"
   con = duckdb.connect(f"{base}/metroeats.duckdb")
   con.execute("CREATE SCHEMA IF NOT EXISTS raw;")
   for tbl, f in {"orders": "fp_orders.csv", "customers": "fp_customers.csv",
                  "restaurants": "fp_restaurants.csv", "menu_items": "fp_menu_items.csv",
                  "drivers": "fp_drivers.csv"}.items():
       con.execute(f"CREATE OR REPLACE TABLE raw.{tbl} AS "
                   f"SELECT * FROM read_csv_auto('{base}/data/{f}', header=True);")
   con.close()
   ```
3. **Install dbt and build the pipeline:**
   ```bash
   %%bash
   pip install -q dbt-core dbt-duckdb
   cd /content/metroeats
   dbt run      --profiles-dir . --select path:models/staging   # staging must exist before the snapshot
   dbt snapshot --profiles-dir .
   dbt run      --profiles-dir .
   dbt test     --profiles-dir .
   dbt docs generate --profiles-dir .
   ```
4. **Run the analytical queries:** execute `queries/window_query_*.sql` against `metroeats.duckdb`, using `duckdb.connect(..., read_only=True)`.
5. **Refresh the dashboard data:** run `scripts/export_marts_for_bi.py`, with `DB_PATH` and `OUT_DIR` set to `/content/metroeats/...`. Download the six CSVs, then in Tableau choose *Data → Replace Data Source*.

**Expected result:** 12 models and 1 snapshot built; `dbt test` reports `PASS=20 WARN=1 ERROR=0` (the warning is the known quantity-outlier check).

`notebooks/metroeats_pipeline.ipynb` is the original development notebook. It keeps the project on Google Drive and includes the debugging iterations described in section 5.

## 9. Assumptions and limitations

- **SCD Type 2 has only one version so far.** The snapshot has been run against a single extract of `fp_customers.csv`, so every customer currently has exactly one row (`is_current = 'Y'`). The point-in-time join logic is in place and tested, but history only builds up as new extracts arrive and `dbt snapshot` is re-run. Until then, "tier at order time" equals "current tier".
- **Surrogate keys are not stable across rebuilds.** Keys are generated with `ROW_NUMBER()`, so a full rebuild with new data can reassign them. That is fine for full-refresh tables queried together, but downstream extracts must be refreshed together. A hash key (e.g. `dbt_utils.generate_surrogate_key`) would be the production fix.
- **Raw load happens outside dbt.** The CSVs are loaded by a Python cell, not `dbt seed` or an orchestrator, so the pipeline is a manual, notebook-driven batch.
- **Some FK tests are missing.** `menu_item_key`, `driver_key` and `date_key` have no `relationships` / `not_null` tests, and `restaurant_key` has no `not_null`. Line items with an unmatched item, driver or date would surface as nulls rather than failing the build.
- **Outliers are flagged, not removed.** The 62 `quantity = 99` rows stay in the fact table with `is_quantity_outlier = true`. Whether they are entry errors or real bulk orders cannot be confirmed from the source data, so excluding them is a reporting choice. Any SQL that skips the flag will over-state revenue.
- **The tip allocation is an approximation.** Splitting the tip evenly across lines keeps order totals correct, but per-item tip figures are not meaningful.
- **Denormalized attributes in orders.** `fp_orders.csv` carries its own copies of customer, restaurant and item attributes. The model uses the master files for dimension attributes, so values typed into orders that disagree with the masters are not reflected.
- **The dashboard is an extract, not live.** Tableau reads CSV exports of the marts, so it is only as fresh as the last export.
- **Revenue excludes cancelled and refunded orders.** Fees, delivery charges and driver payouts are not in the source data, so "commission revenue" is an estimate: `net_item_revenue × commission_rate`.
- **Colab is ephemeral.** Each new session must re-clone the repo, reinstall dbt, and rebuild the database. DuckDB allows only one writer at a time, so close notebook connections (`con.close()`) before running dbt.
- **Synthetic course dataset.** The data covers 2024 orders from a fixed extract; findings illustrate the method and are not market conclusions.

## 10. Milestone evolution

- **M1 – Profiling:** profiled five CSVs, loaded them into DuckDB `raw`, identified casing, null and numeric issues.
- **M2 – Design:** designed the Kimball star schema at line-item grain, with SCD2 on customers.
- **M3 – Build:** implemented staging, intermediate, snapshot and marts in dbt-duckdb, added 20 tests and 3 window-function queries, and resolved DuckDB SQL and snapshot-ordering issues.
- **M4 – Deliver:** built the dashboard on the star schema. The build surfaced the `quantity = 99` outliers and the tip grain mismatch, so both were fixed in dbt (outlier flag + warn test, allocated tip). Then wrote this README and recorded the walkthrough.
