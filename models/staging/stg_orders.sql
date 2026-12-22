select
    order_id,
    customer_id,
    amount,
    lower(status) as status,
    updated_at
from {{ source('raw', 'orders') }}