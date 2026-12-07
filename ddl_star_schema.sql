-- MetroEats Star Schema DDL (DuckDB / dbt Marts & Raw Reference)

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS snapshots;
CREATE SCHEMA IF NOT EXISTS main;

CREATE TABLE IF NOT EXISTS main.dim_customer (
    customer_key BIGINT PRIMARY KEY,
    customer_id INT NOT NULL,
    customer_name VARCHAR,
    customer_email VARCHAR,
    customer_phone VARCHAR,
    customer_zip VARCHAR,
    customer_city VARCHAR,
    customer_state VARCHAR,
    loyalty_tier VARCHAR,
    signup_date DATE,
    effective_date DATE NOT NULL,
    expiration_date DATE NOT NULL,
    is_current VARCHAR(1) NOT NULL
);

CREATE TABLE IF NOT EXISTS main.dim_restaurant (
    restaurant_key BIGINT PRIMARY KEY,
    restaurant_id INT NOT NULL,
    restaurant_name VARCHAR,
    restaurant_cuisine VARCHAR,
    restaurant_zip VARCHAR,
    restaurant_city VARCHAR,
    restaurant_state VARCHAR,
    commission_rate DECIMAL(6, 4),
    is_active BOOLEAN
);

CREATE TABLE IF NOT EXISTS main.dim_menu_item (
    menu_item_key BIGINT PRIMARY KEY,
    item_id INT NOT NULL,
    restaurant_id INT,
    item_name VARCHAR,
    item_category VARCHAR,
    base_price DECIMAL(10, 2)
);

CREATE TABLE IF NOT EXISTS main.dim_driver (
    driver_key BIGINT PRIMARY KEY,
    driver_id INT NOT NULL,
    driver_name VARCHAR,
    vehicle_type VARCHAR,
    region VARCHAR,
    hire_date DATE,
    status VARCHAR
);

CREATE TABLE IF NOT EXISTS main.dim_date (
    date_key INT PRIMARY KEY,
    calendar_date DATE NOT NULL,
    calendar_year INT,
    calendar_quarter INT,
    month_num INT,
    month_name VARCHAR,
    day_of_month INT,
    day_of_week_num INT,
    day_of_week_name VARCHAR,
    is_weekend VARCHAR(1)
);

CREATE TABLE IF NOT EXISTS main.fct_order_items (
    order_item_key BIGINT PRIMARY KEY,
    customer_key BIGINT NOT NULL,
    restaurant_key BIGINT,
    menu_item_key BIGINT,
    driver_key BIGINT,
    date_key INT,
    order_id BIGINT NOT NULL,
    order_status VARCHAR,
    payment_method VARCHAR,
    item_category_final VARCHAR,
    order_datetime TIMESTAMP,
    quantity INT,
    unit_price DECIMAL(10, 2),
    line_total DECIMAL(12, 2),
    discount_amount DECIMAL(12, 2),
    tip_amount DECIMAL(12, 2),
    net_item_revenue DECIMAL(12, 2)
);
