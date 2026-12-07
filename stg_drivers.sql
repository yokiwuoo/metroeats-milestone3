SELECT
    CAST(driver_id AS INT) AS driver_id,
    TRIM(driver_name) AS driver_name,
    UPPER(TRIM(COALESCE(vehicle_type, 'UNKNOWN'))) AS vehicle_type,
    CASE
        WHEN TRIM(COALESCE(region, '')) = '' THEN 'Unknown'
        ELSE UPPER(LEFT(TRIM(region), 1)) || LOWER(SUBSTRING(TRIM(region), 2))
    END AS region,
    CAST(hire_date AS DATE) AS hire_date,
    UPPER(TRIM(COALESCE(status, 'UNKNOWN'))) AS status
FROM {{ source('metroeats_raw', 'drivers') }}
WHERE driver_id IS NOT NULL
