-- Run in a Snowsight worksheet with a role that can create warehouses and databases.
CREATE WAREHOUSE IF NOT EXISTS DBT_LAB_WH
  WAREHOUSE_SIZE = 'XSMALL' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE;
CREATE DATABASE IF NOT EXISTS DBT_LAB;
CREATE SCHEMA IF NOT EXISTS DBT_LAB.RAW;
CREATE SCHEMA IF NOT EXISTS DBT_LAB.ANALYTICS;

USE WAREHOUSE DBT_LAB_WH;
USE SCHEMA DBT_LAB.RAW;

CREATE OR REPLACE TABLE customers (
  customer_id INT, customer_name STRING, email STRING, city STRING, updated_at TIMESTAMP_NTZ);
INSERT INTO customers VALUES
  (1, 'Ana Torres',   'ana@example.com',   'Madrid',    '2026-12-01 09:00:00'),
  (2, 'Ben Carter',   'ben@example.com',   'Boston',    '2026-12-01 09:00:00'),
  (3, 'Chloe Martin', 'chloe@example.com', 'Lyon',      '2026-12-01 09:00:00'),
  (4, 'Diego Ruiz',   'diego@example.com', 'Valencia',  '2026-12-01 09:00:00'),
  (5, 'Emma Stone',   'emma@example.com',  'Denver',    '2026-12-01 09:00:00');

CREATE OR REPLACE TABLE orders (
  order_id INT, customer_id INT, amount NUMBER(10,2), status STRING, updated_at TIMESTAMP_NTZ);
INSERT INTO orders VALUES
  (101, 1, 40.00,  'placed',  '2026-12-01 10:00:00'),
  (102, 2, 25.50,  'shipped', '2026-12-01 10:30:00'),
  (103, 3, 99.99,  'placed',  '2026-12-01 11:00:00'),
  (104, 1, 15.00,  'shipped', '2026-12-01 11:30:00'),
  (105, 4, 60.00,  'placed',  '2026-12-01 12:00:00'),
  (106, 5, 10.25,  'placed',  '2026-12-01 12:30:00');

SELECT 'customers' AS tbl, COUNT(*) AS n FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders;