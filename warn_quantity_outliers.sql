-- Warn (not fail) when sentinel quantities appear, so new bad extracts are surfaced without blocking the build
{{ config(severity='warn') }}

SELECT order_item_key, order_id, quantity, line_total
FROM {{ ref('fct_order_items') }}
WHERE is_quantity_outlier

