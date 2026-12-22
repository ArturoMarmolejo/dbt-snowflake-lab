{# A comment: it never appears in the compiled SQL #}
{% set status_list = ['placed', 'shipped', 'cancelled'] %}
{% set min_amount = 20 %}
{% set env_label = 'dev-like' if target.name == 'dev' else 'not-dev' %}

-- double braces print a value:  target is {{ target.name }}, double the minimum is {{ min_amount * 2 }}
select
    '{{ env_label }}' as environment,
    -- if / elif / else: picks one branch at compile time
    {% if min_amount >= 50 %} 'big' {% elif min_amount >= 20 %} 'medium' {% else %} 'small' {% endif %} as size_label,
    -- for loop with loop.index and loop.last: no trailing comma after the last column
    {% for s in status_list %}
    count_if(status = '{{ s }}') as n_{{ s }}{{ "," if not loop.last }}   -- column {{ loop.index }} of {{ status_list | length }}
    {% endfor %}
from {{ ref('stg_orders') }}

-- whitespace control: the same loop, with a dash inside the tags trimming the blank lines
{% for s in status_list -%}
  {{ s }}{{ ", " if not loop.last }}
{%- endfor %}