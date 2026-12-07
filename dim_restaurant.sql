WITH dedup_restaurants AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY restaurant_id
            ORDER BY is_active DESC NULLS LAST, restaurant_name
        ) AS rn
    FROM {{ ref('stg_restaurants') }}
)
SELECT
    ROW_NUMBER() OVER (ORDER BY restaurant_id) AS restaurant_key,
    restaurant_id,
    restaurant_name,
    restaurant_cuisine,
    restaurant_zip,
    restaurant_city,
    restaurant_state,
    commission_rate,
    is_active
FROM dedup_restaurants
WHERE rn = 1
