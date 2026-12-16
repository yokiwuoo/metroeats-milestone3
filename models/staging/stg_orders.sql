SELECT
    CAST(order_id AS BIGINT) AS order_id,
    CAST(order_datetime AS TIMESTAMP) AS order_datetime,
    CAST(order_datetime AS DATE) AS order_date,
    CAST(customer_id AS INT) AS customer_id,
    TRIM(customer_name) AS order_customer_name,
    LOWER(TRIM(customer_email)) AS order_customer_email,
    CASE
        WHEN TRIM(COALESCE(customer_city, '')) = '' THEN NULL
        ELSE UPPER(LEFT(TRIM(customer_city), 1)) || LOWER(SUBSTRING(TRIM(customer_city), 2))
    END AS order_customer_city,
    TRIM(CAST(customer_zip AS VARCHAR)) AS order_customer_zip,
    UPPER(TRIM(customer_state)) AS order_customer_state,
    CAST(restaurant_id AS INT) AS restaurant_id,
    TRIM(restaurant_name) AS order_restaurant_name,
    CASE
        WHEN TRIM(COALESCE(restaurant_cuisine, '')) = '' THEN 'General'
        ELSE UPPER(LEFT(TRIM(restaurant_cuisine), 1)) || LOWER(SUBSTRING(TRIM(restaurant_cuisine), 2))
    END AS order_restaurant_cuisine,
    CAST(driver_id AS INT) AS driver_id,
    CAST(item_id AS INT) AS item_id,
    TRIM(item_name) AS order_item_name,
    CASE
        WHEN TRIM(COALESCE(item_category, '')) = '' THEN 'Uncategorized'
        ELSE UPPER(LEFT(TRIM(item_category), 1)) || LOWER(SUBSTRING(TRIM(item_category), 2))
    END AS item_category_clean,
    CAST(unit_price AS DECIMAL(10, 2)) AS unit_price,
    CAST(quantity AS INT) AS quantity,
    CAST(line_total AS DECIMAL(12, 2)) AS line_total,
    CAST(COALESCE(discount, 0) AS DECIMAL(12, 2)) AS discount_amount,
    CAST(COALESCE(tip, 0) AS DECIMAL(12, 2)) AS tip_amount,
    UPPER(TRIM(COALESCE(payment_method, 'UNKNOWN'))) AS payment_method,
    UPPER(TRIM(COALESCE(order_status, 'UNKNOWN'))) AS order_status
FROM {{ source('metroeats_raw', 'orders') }}
WHERE order_id IS NOT NULL
  AND item_id IS NOT NULL
