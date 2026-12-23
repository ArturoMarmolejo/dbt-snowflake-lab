{{ config(materialized='view') }}

select
    customer_id,
    customer_name as full_name,
    lower(email) as email,
    city as city_name,
    cast(updated_at as timestamp_ntz) as updated_at
from {{ source('raw', 'customers') }}