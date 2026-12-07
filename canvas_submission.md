# MetroEats Milestone 3 Submission

## 1. Kimball Four-Step Design Documentation
- **Business Process**: Food-delivery marketplace order line-item fulfillment and revenue activity (`orders`, `customers`, `restaurants`, `menu_items`, `drivers`).
- **Grain**: One row per order line item per order in `fct_order_items` (`order_item_key` primary key, 5,011 line items from `fp_orders.csv`).
- **Dimensions**:
  - `dim_customer` (`customer_key` PK; SCD Type 2 from `snap_customers`)
  - `dim_restaurant` (`restaurant_key` PK; deduplicated restaurant attributes and commission rate)
  - `dim_menu_item` (`menu_item_key` PK; item name, category, and base price)
  - `dim_driver` (`driver_key` PK; driver attributes, vehicle type, region, hire date, status)
  - `dim_date` (`date_key` `YYYYMMDD` PK; calendar attributes and weekend flag)
- **Facts & Measures**:
  - Foreign keys: `customer_key`, `restaurant_key`, `menu_item_key`, `driver_key`, `date_key`
  - Degenerate dimensions: `order_id`, `order_status`, `payment_method`, `item_category_final`
  - Measures: `quantity`, `unit_price`, `line_total`, `discount_amount`, `tip_amount`, `net_item_revenue` (`line_total - discount_amount`)

## 2. Star Schema ERD (Mermaid)
~~~mermaid
erDiagram
    FCT_ORDER_ITEMS {
        bigint order_item_key PK
        bigint customer_key FK
        bigint restaurant_key FK
        bigint menu_item_key FK
        bigint driver_key FK
        int date_key FK
        bigint order_id
        varchar order_status
        varchar payment_method
        decimal net_item_revenue
    }
    DIM_CUSTOMER {
        bigint customer_key PK
        int customer_id
        varchar customer_city
        varchar customer_state
        varchar loyalty_tier
        date effective_date
        date expiration_date
        varchar is_current
    }
    DIM_RESTAURANT {
        bigint restaurant_key PK
        int restaurant_id
        varchar restaurant_name
        varchar restaurant_cuisine
        decimal commission_rate
    }
    DIM_MENU_ITEM {
        bigint menu_item_key PK
        int item_id
        varchar item_name
        varchar item_category
        decimal base_price
    }
    DIM_DRIVER {
        bigint driver_key PK
        int driver_id
        varchar driver_name
        varchar vehicle_type
        varchar region
    }
    DIM_DATE {
        int date_key PK
        date calendar_date
        int calendar_year
        int month_num
        varchar is_weekend
    }
    DIM_CUSTOMER ||--o{ FCT_ORDER_ITEMS : "customer_key"
    DIM_RESTAURANT ||--o{ FCT_ORDER_ITEMS : "restaurant_key"
    DIM_MENU_ITEM ||--o{ FCT_ORDER_ITEMS : "menu_item_key"
    DIM_DRIVER ||--o{ FCT_ORDER_ITEMS : "driver_key"
    DIM_DATE ||--o{ FCT_ORDER_ITEMS : "date_key"
~~~

## 3. SCD Decision Table
| Dimension | Strategy | Tracked / Key Columns | Rationale |
| :--- | :--- | :--- | :--- |
| `dim_customer` | SCD Type 2 (`snap_customers`) | `customer_city`, `customer_state`, `customer_zip`, `loyalty_tier`; `effective_date`, `expiration_date`, `is_current` | Preserves point-in-time customer location/tier for historical orders while supporting `is_current = 'Y'` rollups; initial snapshot start date anchored to `1900-01-01`. |
| `dim_restaurant` | Type 1 (Deduplicated) | `restaurant_id`, `restaurant_name`, `restaurant_cuisine`, `restaurant_city`, `restaurant_state`, `commission_rate`, `is_active` | One clean row per restaurant to prevent join fan-out. |
| `dim_menu_item` | Type 1 | `item_id`, `restaurant_id`, `item_name`, `item_category`, `base_price` | Provides item catalog attributes and base price. |
| `dim_driver` | Type 1 | `driver_id`, `driver_name`, `vehicle_type`, `region`, `hire_date`, `status` | Provides courier attributes and operating region. |
| `dim_date` | Static Calendar | `date_key`, `calendar_date`, `calendar_year`, `calendar_quarter`, `month_num`, `is_weekend` | Supports time-series slicing and rolling/lag window calculations. |

## 4. Dimensional Modeling Q&A
- **Why line-item grain instead of order-header grain?** Orders can contain multiple items with distinct categories, quantities, and discounts; keeping line-item grain preserves item/category/revenue detail while order-level metrics use `COUNT(DISTINCT order_id)` or order-level CTEs before windowing.
- **How is SCD Type 2 and initial snapshot date boundary handled?** `snap_customers` tracks changes on location and loyalty tier, while `dim_customer` sets the earliest version `effective_date` to `1900-01-01` (with current-version fallback) so historical orders prior to snapshot creation still match cleanly.
- **Why keep `order_id`, `order_status`, and `payment_method` as degenerate dimensions?** They are high-cardinality or transaction-level attributes without rich separate dimension tables, so keeping them on `fct_order_items` avoids unnecessary joins and extra dimension tables.
- **What `dbt-duckdb` adjustments were required?** Removed trailing semicolons from SQL models/tests, ran staging views before `dbt snapshot`, replaced `INITCAP` with standard string casing/slicing expressions, and persisted the project and DuckDB file on Google Drive.

## 5. Evolution Note (Milestone 1 -> Milestone 2 -> Milestone 3)
- **Milestone 1**: Profiled the five MetroEats CSVs (`fp_orders` 5,011 rows, `fp_customers` 200 rows, `fp_restaurants` 42 rows, `fp_menu_items` 150 rows, `fp_drivers` 30 rows), loaded them into DuckDB `raw`, and identified casing, null, and numeric edge cases.
- **Milestone 2**: Designed the Kimball star schema around `fct_order_items` at the order line-item grain, paired with `dim_customer` (SCD Type 2), `dim_restaurant`, `dim_menu_item`, `dim_driver`, and `dim_date`.
- **Milestone 3**: Implemented `staging` views, `int_order_item_metrics`, `snap_customers`, `marts` tables, 20 passing dbt tests, and 3 window-function analytical queries, resolving DuckDB SQL/snapshot boundary details along the way.
