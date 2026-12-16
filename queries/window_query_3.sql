WITH daily_rev AS (
    SELECT
        d.calendar_date,
        d.day_of_week_name,
        d.is_weekend,
        COUNT(DISTINCT f.order_id) AS order_count,
        SUM(f.net_item_revenue) AS daily_net_revenue
    FROM main.fct_order_items f
    JOIN main.dim_date d
        ON f.date_key = d.date_key
    WHERE UPPER(f.order_status) NOT IN ('CANCELLED', 'CANCELED', 'REFUNDED')
    GROUP BY
        d.calendar_date,
        d.day_of_week_name,
        d.is_weekend
)
SELECT
    calendar_date,
    day_of_week_name,
    is_weekend,
    order_count,
    ROUND(daily_net_revenue, 2) AS daily_net_revenue,
    ROUND(
        AVG(daily_net_revenue) OVER (
            ORDER BY calendar_date
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS rolling_7d_avg_net_revenue,
    ROUND(
        daily_net_revenue - LAG(daily_net_revenue) OVER (ORDER BY calendar_date),
        2
    ) AS dod_net_revenue_change
FROM daily_rev
ORDER BY calendar_date
LIMIT 30;
