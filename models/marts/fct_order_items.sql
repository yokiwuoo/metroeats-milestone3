WITH current_customers AS (
    SELECT *
    FROM {{ ref('dim_customer') }}
    WHERE is_current = 'Y'
)
SELECT
    ROW_NUMBER() OVER (ORDER BY m.order_id, m.item_id) AS order_item_key,
    COALESCE(c.customer_key, cc.customer_key) AS customer_key,
    r.restaurant_key,
    mi.menu_item_key,
    d.driver_key,
    dt.date_key,
    m.order_id,
    m.order_status,
    m.payment_method,
    m.item_category_final,
    m.is_quantity_outlier,
    m.order_datetime,
    m.quantity,
    m.unit_price,
    m.line_total,
    m.discount_amount,
    m.tip_amount,
    m.tip_amount_allocated,
    m.net_item_revenue
FROM {{ ref('int_order_item_metrics') }} m
LEFT JOIN {{ ref('dim_customer') }} c
    ON m.customer_id = c.customer_id
   AND m.order_date >= c.effective_date
   AND m.order_date < c.expiration_date
LEFT JOIN current_customers cc
    ON m.customer_id = cc.customer_id
LEFT JOIN {{ ref('dim_restaurant') }} r
    ON m.restaurant_id = r.restaurant_id
LEFT JOIN {{ ref('dim_menu_item') }} mi
    ON m.item_id = mi.item_id
LEFT JOIN {{ ref('dim_driver') }} d
    ON m.driver_id = d.driver_id
LEFT JOIN {{ ref('dim_date') }} dt
    ON m.order_date = dt.calendar_date
