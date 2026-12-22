select
    payment_id,
    order_id,
    payment_method,
    amount_cents,
    {{ cents_to_dollars('amount_cents') }} as amount_dollars,
    created_at
from {{ source('raw', 'payments') }}
{{ limit_data_in_dev('created_at') }}