{{ config(
    materialized='incremental',
    unique_key='order_id',
    incremental_strategy='merge',
    on_schema_change='append_new_columns'
) }}

select
    order_id,
    customer_id,
    order_amount as amount,
    order_status as status,
    updated_at,
    'USD' as currency
from {{ ref('stg_orders') }}

{% if is_incremental() %}
  where updated_at >= (select dateadd('hour', -3, max(updated_at)) from {{ this }})
{% endif %}