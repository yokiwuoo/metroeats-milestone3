WITH bounds AS (
    SELECT
        COALESCE(MIN(order_date), DATE '2024-01-01') AS min_d,
        COALESCE(MAX(order_date), DATE '2026-12-31') AS max_d
    FROM {{ ref('stg_orders') }}
),
date_series AS (
    SELECT CAST(d AS DATE) AS calendar_date
    FROM bounds,
         GENERATE_SERIES(min_d, max_d, INTERVAL 1 DAY) AS t(d)
)
SELECT
    CAST(STRFTIME(calendar_date, '%Y%m%d') AS INT) AS date_key,
    calendar_date,
    EXTRACT(YEAR FROM calendar_date)::INT AS calendar_year,
    EXTRACT(QUARTER FROM calendar_date)::INT AS calendar_quarter,
    EXTRACT(MONTH FROM calendar_date)::INT AS month_num,
    STRFTIME(calendar_date, '%B') AS month_name,
    EXTRACT(DAY FROM calendar_date)::INT AS day_of_month,
    EXTRACT(ISODOW FROM calendar_date)::INT AS day_of_week_num,
    STRFTIME(calendar_date, '%A') AS day_of_week_name,
    CASE WHEN EXTRACT(ISODOW FROM calendar_date) IN (6, 7) THEN 'Y' ELSE 'N' END AS is_weekend
FROM date_series
