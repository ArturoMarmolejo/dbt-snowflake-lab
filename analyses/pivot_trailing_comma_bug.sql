{# BUG ON PURPOSE: a plain comma after every column, including the last #}
{% set payment_methods = ['card', 'paypal', 'bank_transfer', 'gift_card'] %}

select
    order_id,
    {% for method in payment_methods %}
    sum(case when payment_method = '{{ method }}' then amount_dollars else 0 end) as {{ method }}_amount,
    {% endfor %}
from {{ ref('stg_payments') }}
group by order_id