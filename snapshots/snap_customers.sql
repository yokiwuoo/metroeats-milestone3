{% snapshot snap_customers %}

{{
    config(
      target_schema='snapshots',
      unique_key='customer_id',
      strategy='check',
      check_cols=['customer_city', 'customer_state', 'customer_zip', 'loyalty_tier'],
      invalidate_hard_deletes=True
    )
}}

SELECT
    customer_id,
    customer_name,
    customer_email,
    customer_phone,
    customer_zip,
    customer_city,
    customer_state,
    loyalty_tier,
    signup_date
FROM {{ ref('stg_customers') }}

{% endsnapshot %}
