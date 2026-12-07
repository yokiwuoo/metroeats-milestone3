WITH customer_orders AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.loyalty_tier,
        f.order_id,
        CAST(f.order_datetime AS DATE) AS order_date,
        SUM(f.net_item_revenue) AS order_net_revenue
    FROM main.fct_order_items f
    JOIN main.dim_customer c
        ON f.customer_key = c.customer_key
    WHERE UPPER(f.order_status) NOT IN ('CANCELLED', 'CANCELED', 'REFUNDED')
    GROUP BY
        c.customer_id,
        c.customer_name,
        c.loyalty_tier,
        f.order_id,
        CAST(f.order_datetime AS DATE)
)
SELECT
    customer_id,
    customer_name,
    loyalty_tier,
    order_id,
    order_date,
    ROUND(order_net_revenue, 2) AS order_net_revenue,
    ROW_NUMBER() OVER (
        PARTITION BY customer_id
        ORDER BY order_date, order_id
    ) AS customer_order_seq,
    ROUND(
        SUM(order_net_revenue) OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS cumulative_net_revenue,
    DATE_DIFF(
        'day',
        LAG(order_date) OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
        ),
        order_date
    ) AS days_since_prev_order
FROM customer_orders
ORDER BY customer_id, customer_order_seq
LIMIT 30;
