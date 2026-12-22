# Jinja in dbt: notes, examples and compiled SQL

Everything below was run on Snowflake with dbt 1.12. The compiled output for every example is saved in
`docs/evidence/jinja/`. The Jinja source files are in `analyses/`, `macros/` and `models/`.

## 1. Cheat sheet (my own examples)

| Syntax | What it does | My example | What it compiled to |
|---|---|---|---|
| `{{ ... }}` | Prints a value | `{{ target.name }}`, `{{ min_amount * 2 }}` | `dev`, `40` |
| `{% ... %}` | A statement (no output of its own) | `{% set %}`, `{% if %}`, `{% for %}` | nothing, or the text inside |
| `{# ... #}` | A comment that never reaches SQL | `{# A comment ... #}` | removed completely |
| `{% set %}` | Stores a value | `{% set status_list = ['placed','shipped','cancelled'] %}` | used later in the loop |
| `{% if %} / {% elif %} / {% else %}` | Picks one branch at compile time | `min_amount >= 20` | `'medium'` (the other branches vanish) |
| `{% for %}` | Repeats a block | one `count_if` per status | 3 columns |
| `loop.index` | Position in the loop, from 1 | `-- column {{ loop.index }} of 3` | `column 1 of 3`, `2 of 3`, `3 of 3` |
| `loop.last` | True on the last item | `{{ "," if not loop.last }}` | comma on the first two only |
| `{%- -%}` | Trims whitespace and blank lines | loop over the statuses | `placed, shipped, cancelled` on one line |
| `\| length`, `\| join` | Filters | `status_list \| length`, `methods \| join(', ')` | `3`, `bank_transfer, card, ...` |
| `var('x', default)` | Project variable with a default | `var('start_date', '2026-01-01')` | `'2026-01-01'`, or the `--vars` value |

Warning: Jinja also runs inside SQL comments. Writing `{% if %}` or `{{ }}` in a `--` comment
caused a compilation error, because dbt does not know it is a comment. Describe syntax in words there.

## 2. Jinja source next to compiled SQL

| Item | Jinja source | Compiled SQL (evidence) |
|---|---|---|
| Syntax demo | `analyses/jinja_syntax_demo.sql` | `docs/evidence/jinja/01_compiled_syntax_demo.sql` |
| Macros, dev vs prod | `macros/cents_to_dollars.sql`, `macros/limit_data_in_dev.sql`, `models/staging/stg_payments.sql` | `02_macros_dev_vs_prod.txt` |
| Pivot loop and the trailing-comma bug | `models/marts/payments_by_method.sql`, `analyses/pivot_trailing_comma_bug.sql` | `03_pivot_loop.txt` |
| `var()` and `--vars` | `models/marts/payments_since_start.sql` | `04_var_and_vars.txt` |
| `execute` and `run_query` | `analyses/dynamic_methods.sql` | `05_execute_run_query.txt` |

### The pivot loop

```sql
{% set payment_methods = ['card', 'paypal', 'bank_transfer', 'gift_card'] %}
select order_id,
{% for method in payment_methods %}
  sum(case when payment_method = '{{ method }}' then amount_dollars else 0 end) as {{ method }}_amount{{ "," if not loop.last }}
{% endfor %}
from {{ ref('stg_payments') }} group by order_id
```

The buggy version used a plain `,` after every column. It compiled to a comma right before `from`, which
Snowflake rejects. `{{ "," if not loop.last }}` leaves the last column without a comma.

### The two macros

- `cents_to_dollars(column_name, scale=2)` returns `round(<column> / 100.0, <scale>)`. The default scale is 2.
  It is used in `stg_payments` and in `payments_since_start` (with `sum(amount_cents)` as the argument).
- `limit_data_in_dev(column_name, days=3)` adds `where <column> >= dateadd('day', -3, current_timestamp())`
  only when `target.name == 'dev'`. Compiled for dev it has the filter (5 of 11 payments); compiled with
  `--target prod` it has none (all 11).

### The variable

`var('start_date', '2026-01-01')` gave 11 payments and 387.74 dollars by default.
`--vars '{"start_date": "2026-12-21"}'` changed the compiled SQL to `'2026-12-21'` and gave 1 payment, 12 dollars.

## 3. Compile time versus run time

dbt works in two separate phases.

1. **Compile time (on my computer, before any query).** Jinja runs, and only Jinja. `{{ }}`, `{% if %}`,
   `{% for %}`, `var()`, macros and `target.name` are all evaluated, and the result is plain SQL text. Jinja has
   no access to the data. `target.name == 'dev'` is decided here, which is why the dev filter exists or not in the compiled file.
2. **Run time (inside Snowflake).** The warehouse runs the compiled SQL. SQL functions such as
   `current_timestamp()` and `sum()` are evaluated here, on the data. In `limit_data_in_dev`, the `if` is Jinja (compile time)
   but `current_timestamp()` is SQL (run time).

Because Jinja only builds text, always read the file in `target/compiled/` when something looks wrong.

### `execute` and `run_query`

- `run_query(sql)` sends a query to the warehouse **during compile** and returns the result to Jinja. It is how Jinja can
  learn something from the data, for example