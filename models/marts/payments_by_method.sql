{% set payment_methods = ['card', 'paypal', 'bank_transfer', 'gift_card'] %}

select
    order_id,
    {% for method in payment_methods %}
    sum(case when payment_method = '{{ method }}' then amount_dollars else 0 end) as {{ method }}_amount{{ "," if not loop.last }}
    {% endfor %}
from {{ ref('stg_payments') }}
group by order_id