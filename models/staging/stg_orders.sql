{{ config(materialized='view') }}

select
    order_id,
    customer_id,
    cast(amount as number(10, 2)) as order_amount,
    lower(status) as order_status,
    cast(updated_at as timestamp_ntz) as updated_at
from {{ source('raw', 'orders') }}