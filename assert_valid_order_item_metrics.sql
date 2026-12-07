-- Custom test: verify no negative line_total or zero/negative quantity in fct_order_items
SELECT
    order_item_key,
    order_id,
    quantity,
    line_total
FROM {{ ref('fct_order_items') }}
WHERE quantity <= 0
   OR line_total < 0
