SELECT
    CAST(restaurant_id AS INT) AS restaurant_id,
    TRIM(restaurant_name) AS restaurant_name,
    CASE
        WHEN TRIM(COALESCE(cuisine, '')) = '' THEN 'General'
        ELSE UPPER(LEFT(TRIM(cuisine), 1)) || LOWER(SUBSTRING(TRIM(cuisine), 2))
    END AS restaurant_cuisine,
    TRIM(CAST(zip AS VARCHAR)) AS restaurant_zip,
    CASE
        WHEN TRIM(COALESCE(city, '')) = '' THEN NULL
        ELSE UPPER(LEFT(TRIM(city), 1)) || LOWER(SUBSTRING(TRIM(city), 2))
    END AS restaurant_city,
    UPPER(TRIM(state)) AS restaurant_state,
    CAST(COALESCE(commission_rate, 0) AS DECIMAL(6, 4)) AS commission_rate,
    CAST(is_active AS BOOLEAN) AS is_active
FROM {{ source('metroeats_raw', 'restaurants') }}
WHERE restaurant_id IS NOT NULL
