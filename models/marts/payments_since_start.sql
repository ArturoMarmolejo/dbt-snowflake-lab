{% set start_date = var('start_date', '2026-01-01') %}

select
    '{{ start_date }}' as start_date_used,
    count(*) as payments,
    {{ cents_to_dollars('sum(amount_cents)') }} as total_dollars
from {{ source('raw', 'payments') }}
where created_at >= '{{ start_date }}'