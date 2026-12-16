SELECT
    ROW_NUMBER() OVER (ORDER BY item_id) AS menu_item_key,
    item_id,
    restaurant_id,
    item_name,
    item_category,
    base_price
FROM {{ ref('stg_menu_items') }}
