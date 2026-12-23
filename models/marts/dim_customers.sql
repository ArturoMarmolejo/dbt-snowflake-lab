{{ config(materialized='table') }}

-- One row per customer, with order totals taken from the incremental fact table.
select
    c.customer_id,
    c.full_name,
    c.email,
    c.city_name,
    count(o.order_id) as lifetime_orders,
    coalesce(sum(o.amount), 0) as lifetime_amount,
    min(o.updated_at) as first_order_at,
    max(o.updated_at) as last_order_at
from {{ ref('stg_customers') }} c
left join {{ ref('fct_orders') }} o
    on o.customer_id = c.customer_id
group by c.customer_id, c.full_name, c.email, c.city_name