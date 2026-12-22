{% snapshot customers_snapshot %}

{{ config(
    target_schema='ANALYTICS',
    unique_key='customer_id',
    strategy='timestamp',
    updated_at='updated_at'
) }}

select
    customer_id,
    customer_name,
    email,
    city,
    updated_at
from {{ source('raw', 'customers') }}

{% endsnapshot %}