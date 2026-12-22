-- Run in a Snowsight worksheet. Dates are relative to "now" so the dev filter has something to cut.
USE WAREHOUSE DBT_LAB_WH;
CREATE OR REPLACE TABLE DBT_LAB.RAW.payments (
  payment_id INT, order_id INT, payment_method STRING, amount_cents INT, created_at TIMESTAMP_NTZ);

INSERT INTO DBT_LAB.RAW.payments
SELECT column1, column2, column3, column4, DATEADD('day', column5, CURRENT_TIMESTAMP())::TIMESTAMP_NTZ
FROM VALUES
  (1, 101, 'card',          4000, -10),
  (2, 102, 'paypal',        2550,  -9),
  (3, 103, 'card',          5000,  -8),
  (4, 103, 'gift_card',     4999,  -8),
  (5, 104, 'bank_transfer', 1500,  -6),
  (6, 105, 'card',          6000,  -4),
  (7, 106, 'paypal',        1025,  -2),
  (8, 107, 'card',          3000,  -2),
  (9, 108, 'bank_transfer', 7500,  -1),
  (10, 109, 'gift_card',    2000,  -1),
  (11, 110, 'card',         1200,   0);

SELECT COUNT(*) AS n, SUM(amount_cents) AS total_cents FROM DBT_LAB.RAW.payments;