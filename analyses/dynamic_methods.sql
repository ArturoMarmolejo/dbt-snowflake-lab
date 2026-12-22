{% set methods = [] %}
{% if execute %}
  {% set results = run_query("select distinct payment_method from " ~ source('raw', 'payments') ~ " order by 1") %}
  {% set methods = results.columns[0].values() %}
{% endif %}

-- methods found at compile time: {{ methods | join(', ') }}
select
{% for m in methods %}
    count_if(payment_method = '{{ m }}') as n_{{ m }}{{ "," if not loop.last }}
{% endfor %}
from {{ source('raw', 'payments') }}