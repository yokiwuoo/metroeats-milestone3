SELECT
    CAST(item_id AS INT) AS item_id,
    CAST(restaurant_id AS INT) AS restaurant_id,
    TRIM(item_name) AS item_name,
    CASE
        WHEN TRIM(COALESCE(item_category, '')) = '' THEN 'Uncategorized'
        ELSE UPPER(LEFT(TRIM(item_category), 1)) || LOWER(SUBSTRING(TRIM(item_category), 2))
    END AS item_category,
    CAST(base_price AS DECIMAL(10, 2)) AS base_price
FROM {{ source('metroeats_raw', 'menu_items') }}
WHERE item_id IS NOT NULL
