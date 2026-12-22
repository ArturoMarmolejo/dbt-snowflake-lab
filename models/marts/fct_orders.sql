{{ config(
    materialized='incremental',
    unique_key='order_id',
    incremental_strategy='merge',
    on_schema_change='append_new_columns'
) }}

select
    order_id,
    customer_id,
    amount,
    status,
    updated_at,
    'USD' as currency
from {{ ref('stg_orders') }}

{% if is_incremental() %}
  -- lookback: re-read the last 3 hours before the newest row already loaded
  where updated_at >= (select dateadd('hour', -3, max(updated_at)) from {{ this }})
{% endif %}