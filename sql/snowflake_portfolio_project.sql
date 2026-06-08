-- ============================================================
-- Snowflake Portfolio Project: Sales Data Warehouse
-- Author      : Adeel Masood
-- Date        : June 2026
-- Description : End-to-end data pipeline using staged CSV files,
--               raw tables, and analytics queries in Snowflake.
-- Tables      : customers, products, orders, payments, regions
-- ============================================================


-- ============================================================
-- STEP 1: DATABASE & SCHEMA SETUP
-- ============================================================
-- A database is the top-level container.
-- A schema organizes tables inside the database.

CREATE DATABASE IF NOT EXISTS snowflake_portfolio;
CREATE SCHEMA IF NOT EXISTS snowflake_portfolio.sales_dw;

USE DATABASE snowflake_portfolio;
USE SCHEMA sales_dw;


-- ============================================================
-- STEP 2: CREATE INTERNAL STAGE
-- ============================================================
-- A stage is a temporary holding area for files before loading.
-- Files are uploaded here first, then copied into tables.

CREATE OR REPLACE STAGE sales_stage
    FILE_FORMAT = (
        TYPE                        = 'CSV'
        FIELD_OPTIONALLY_ENCLOSED_BY = '"'
        SKIP_HEADER                 = 1
    );

-- Verify files in stage
-- LIST @sales_stage;


-- ============================================================
-- STEP 3: CREATE RAW TABLES
-- ============================================================
-- Tables define the structure (columns and data types)
-- before data is loaded into them.

CREATE OR REPLACE TABLE customers (
    customer_id     INTEGER,
    customer_name   STRING,
    region          STRING,
    signup_date     DATE
);

CREATE OR REPLACE TABLE products (
    product_id      INTEGER,
    product_name    STRING,
    category        STRING,
    price           FLOAT
);

CREATE OR REPLACE TABLE orders (
    order_id        INTEGER,
    customer_id     INTEGER,
    product_id      INTEGER,
    quantity        INTEGER,
    order_total     FLOAT,
    order_date      DATE
);

CREATE OR REPLACE TABLE payments (
    payment_id      INTEGER,
    order_id        INTEGER,
    payment_status  STRING,
    payment_method  STRING
);

CREATE OR REPLACE TABLE regions (
    region_id           INTEGER,
    region_name         STRING,
    country             STRING,
    sales_zone          STRING,
    region_manager      STRING,
    customer_count      INTEGER,
    order_count         INTEGER,
    total_order_value   FLOAT
);


-- ============================================================
-- STEP 4: LOAD DATA USING COPY INTO
-- ============================================================
-- COPY INTO reads files from the stage and loads them into tables.
-- FORCE = TRUE reloads files even if already processed.
-- Note: In production, avoid FORCE = TRUE to prevent duplicates.

COPY INTO customers
    FROM @sales_stage/customers.csv
    FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
    FORCE = TRUE;

COPY INTO products
    FROM @sales_stage/products.csv
    FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
    FORCE = TRUE;

COPY INTO orders
    FROM @sales_stage/orders.csv
    FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
    FORCE = TRUE;

COPY INTO payments
    FROM @sales_stage/payments.csv
    FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
    FORCE = TRUE;

COPY INTO regions
    FROM @sales_stage/regions.csv
    FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
    FORCE = TRUE;

-- Verify row counts after loading
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers UNION ALL
SELECT 'products',                 COUNT(*)              FROM products  UNION ALL
SELECT 'orders',                   COUNT(*)              FROM orders    UNION ALL
SELECT 'payments',                 COUNT(*)              FROM payments  UNION ALL
SELECT 'regions',                  COUNT(*)              FROM regions;

-- Expected: customers=50, products=20, orders=200, payments=200, regions=4


-- ============================================================
-- STEP 5: ANALYTICS QUERIES
-- ============================================================


-- Query 1: Total Revenue by Region
-- Business question: Which region generates the most revenue?
-- Insight: Northeast leads in order volume; West leads in avg order value.

SELECT
    c.region,
    COUNT(o.order_id)            AS total_orders,
    SUM(o.order_total)           AS total_revenue,
    ROUND(AVG(o.order_total), 2) AS avg_order_value
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.region
ORDER BY total_revenue DESC;


-- Query 2: Top 5 Products by Revenue
-- Business question: Which products drive the most revenue?
-- Insight: Fitness category dominates; Electronics sells most units but at lower price.

SELECT
    p.product_name,
    p.category,
    SUM(o.quantity)    AS units_sold,
    SUM(o.order_total) AS total_revenue
FROM orders o
JOIN products p ON o.product_id = p.product_id
GROUP BY p.product_name, p.category
ORDER BY total_revenue DESC
LIMIT 5;


-- Query 3: Monthly Revenue Trend
-- Business question: Is revenue growing month over month?
-- Insight: March 2025 was peak revenue; decline observed from June onwards.

SELECT
    DATE_TRUNC('MONTH', order_date) AS sales_month,
    COUNT(order_id)                  AS total_orders,
    SUM(order_total)                 AS monthly_revenue
FROM orders
GROUP BY sales_month
ORDER BY sales_month;


-- Query 4: Revenue by Payment Method
-- Business question: How do customers prefer to pay?
-- Insight: PayPal generates more revenue despite fewer transactions than Credit Card.

SELECT
    pay.payment_method,
    COUNT(pay.payment_id) AS transaction_count,
    SUM(o.order_total)    AS total_revenue
FROM payments pay
JOIN orders o ON pay.order_id = o.order_id
GROUP BY pay.payment_method
ORDER BY total_revenue DESC;


-- Query 5: Top 5 Customers by Total Spend
-- Business question: Who are our most valuable customers?
-- Insight: Customer_4 (West) spends most despite fewest orders — highest value customer.

SELECT
    c.customer_name,
    c.region,
    COUNT(o.order_id) AS total_orders,
    SUM(o.order_total) AS total_spent
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.customer_name, c.region
ORDER BY total_spent DESC
LIMIT 5;


-- ============================================================
-- END OF PROJECT
-- ============================================================