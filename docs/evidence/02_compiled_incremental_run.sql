

select
    order_id,
    customer_id,
    amount,
    status,
    updated_at
from DBT_LAB.ANALYTICS.stg_orders


  -- lookback: re-read the last 3 hours before the newest row already loaded
  where updated_at >= (select dateadd('hour', -3, max(updated_at)) from DBT_LAB.ANALYTICS.fct_orders)
