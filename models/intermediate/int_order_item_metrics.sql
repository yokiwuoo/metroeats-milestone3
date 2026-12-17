WITH orders AS (
    SELECT * FROM {{ ref('stg_orders') }}
),
menu_items AS (
    SELECT * FROM {{ ref('stg_menu_items') }}
)
SELECT
    o.order_id,
    o.item_id,
    o.customer_id,
    o.restaurant_id,
    o.driver_id,
    o.order_datetime,
    o.order_date,
    o.order_status,
    o.payment_method,
    COALESCE(o.item_category_clean, m.item_category, 'Uncategorized') AS item_category_final,
    o.quantity,
    o.unit_price,
    o.line_total,
    o.discount_amount,
    o.tip_amount,
    -- tip is recorded at order level and repeated on every line; allocate it so SUM() is correct at line grain
    CAST(o.tip_amount / COUNT(*) OVER (PARTITION BY o.order_id) AS DECIMAL(12, 4)) AS tip_amount_allocated,
    -- quantity 99 is a sentinel / entry error found during dashboard build (55 delivered rows, ~48% of raw revenue)
    CASE WHEN o.quantity >= 99 THEN TRUE ELSE FALSE END AS is_quantity_outlier,
    (o.line_total - o.discount_amount) AS net_item_revenue
FROM orders o
LEFT JOIN menu_items m
    ON o.item_id = m.item_id
