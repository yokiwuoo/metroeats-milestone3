SELECT
    ROW_NUMBER() OVER (ORDER BY driver_id) AS driver_key,
    driver_id,
    driver_name,
    vehicle_type,
    region,
    hire_date,
    status
FROM {{ ref('stg_drivers') }}
