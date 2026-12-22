-- Business rule: an order amount can never be negative.
-- A singular test passes when it returns zero rows.
select order_id, amount
from {{ ref('stg_orders') }}
where amount < 0