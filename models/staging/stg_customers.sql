SELECT
    CAST(customer_id AS INT) AS customer_id,
    TRIM(first_name) AS first_name,
    TRIM(last_name) AS last_name,
    TRIM(first_name) || ' ' || TRIM(last_name) AS customer_name,
    LOWER(TRIM(email)) AS customer_email,
    TRIM(CAST(phone AS VARCHAR)) AS customer_phone,
    TRIM(CAST(zip AS VARCHAR)) AS customer_zip,
    CASE
        WHEN TRIM(COALESCE(city, '')) = '' THEN NULL
        ELSE UPPER(LEFT(TRIM(city), 1)) || LOWER(SUBSTRING(TRIM(city), 2))
    END AS customer_city,
    UPPER(TRIM(state)) AS customer_state,
    UPPER(TRIM(COALESCE(loyalty_tier, 'STANDARD'))) AS loyalty_tier,
    CAST(signup_date AS DATE) AS signup_date
FROM {{ source('metroeats_raw', 'customers') }}
WHERE customer_id IS NOT NULL
