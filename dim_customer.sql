WITH snap_with_order AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY dbt_valid_from ASC) AS version_num
    FROM {{ ref('snap_customers') }}
)
SELECT
    ROW_NUMBER() OVER (ORDER BY customer_id, dbt_valid_from) AS customer_key,
    customer_id,
    customer_name,
    customer_email,
    customer_phone,
    customer_zip,
    customer_city,
    customer_state,
    loyalty_tier,
    signup_date,
    CASE
        WHEN version_num = 1 THEN DATE '1900-01-01'
        ELSE CAST(dbt_valid_from AS DATE)
    END AS effective_date,
    COALESCE(CAST(dbt_valid_to AS DATE), DATE '9999-12-31') AS expiration_date,
    CASE WHEN dbt_valid_to IS NULL THEN 'Y' ELSE 'N' END AS is_current
FROM snap_with_order
