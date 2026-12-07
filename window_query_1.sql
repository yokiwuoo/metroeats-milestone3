WITH restaurant_rev AS (
    SELECT
        r.restaurant_cuisine,
        r.restaurant_id,
        r.restaurant_name,
        r.restaurant_city,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.net_item_revenue) AS net_revenue
    FROM main.fct_order_items f
    JOIN main.dim_restaurant r
        ON f.restaurant_key = r.restaurant_key
    WHERE UPPER(f.order_status) NOT IN ('CANCELLED', 'CANCELED', 'REFUNDED')
    GROUP BY
        r.restaurant_cuisine,
        r.restaurant_id,
        r.restaurant_name,
        r.restaurant_city
)
SELECT
    restaurant_cuisine,
    restaurant_id,
    restaurant_name,
    restaurant_city,
    total_orders,
    ROUND(net_revenue, 2) AS net_revenue,
    RANK() OVER (
        PARTITION BY restaurant_cuisine
        ORDER BY net_revenue DESC
    ) AS cuisine_revenue_rank,
    ROUND(
        100.0 * net_revenue / NULLIF(SUM(net_revenue) OVER (PARTITION BY restaurant_cuisine), 0),
        2
    ) AS pct_of_cuisine_revenue
FROM restaurant_rev
ORDER BY restaurant_cuisine, cuisine_revenue_rank, restaurant_name
LIMIT 25;
