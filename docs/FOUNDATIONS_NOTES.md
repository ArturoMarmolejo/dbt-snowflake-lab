# dbt foundations on Snowflake

Branch `feature/foundations`. dbt Core 1.12 with `dbt-snowflake` 1.12, Python 3.12.

## 1. Project setup and safe credentials

- dbt Core with a profile named `dbt_snowflake_lab`. The profile lives in `~/.dbt/profiles.yml`, **outside the repository**.
- Login uses a key pair (the private key file is also outside the repo). `.gitignore` excludes `*.p8`, `target/` and `logs/`.
- No password, key or account name is committed. Check: `git ls-files | grep -E "\.p8$|profiles.yml"` returns nothing.
- `dbt debug` ends with "All checks passed!".

## 2. Sources and freshness

`models/staging/sources.yml` declares two raw tables in `DBT_LAB.RAW`: `customers` and `orders`.
`orders` has a freshness rule on `updated_at`: warn after 30 days, error after 90 days.
The sample data is static, so the limits are generous. In a real pipeline they would be hours, matching the load schedule.
`dbt source freshness` passed (`docs/evidence/foundations/03_source_freshness.txt`).

## 3. Staging models (views, built with `source()`)

| Model | Renames | Casts and cleaning |
|---|---|---|
| `stg_orders` | `amount` to `order_amount`, `status` to `order_status` | `cast(amount as number(10,2))`, `lower(status)`, `cast(updated_at as timestamp_ntz)` |
| `stg_customers` | `customer_name` to `full_name`, `city` to `city_name` | `lower(email)`, `cast(updated_at as timestamp_ntz)` |

Staging does one-to-one cleanup of a source table and nothing else: no joins, no business logic.

## 4. Mart model (table, built with `ref()`)

`models/marts/dim_customers.sql` is a table with one row per customer: name, email, city, lifetime orders,
lifetime amount, first and last order time. It reads `ref('stg_customers')` and `ref('fct_orders')`.

## 5. Lineage

![Lineage graph of dim_customers](screenshots/lineage_dim_customers.png)

The graph (`+dim_customers+` in dbt docs) shows `raw.orders` to `stg_orders` to `fct_orders`, and `raw.customers` to
`stg_customers`, both feeding `dim_customers`.

## 6. What `ref()` does

`ref('model')` does three things: it writes the correct database and schema for the current target (so the same code works
in dev and prod), it records that this model depends on that one, and it lets dbt build everything in the right order and draw the lineage graph.
`source()` does the same for raw tables. Hard-coded table names would give none of that.

## 7. Materializations: when to choose each

| Type | What dbt creates | Good when | Watch out for |
|---|---|---|---|
| view | A saved query; no data stored | Light cleanup that must always be current (staging) | Slow if the query is heavy or many views are stacked |
| table | A real table, rebuilt in full on every run | Marts that are read often and are small to medium | Full rebuild cost grows with the data |
| incremental | A table where each run only adds or updates new rows | Large fact tables that keep growing | Needs a unique key and a late-data window; harder to get right |
| ephemeral | Nothing in the warehouse; the SQL is inserted into dependants as a CTE | Small helper logic used by one or two models | Cannot be queried or tested on its own; big CTE chains are hard to debug |

My choices: staging models are views (cheap, always current, one-to-one cleanup). `fct_orders` is incremental
(it grows, and re-reading a lookback window is cheap). `dim_customers` is a table (small, joined and read often).
I did not use ephemeral here; I would use it for a small reusable calculation with no value on its own.

## 8. Build output

`dbt build`: `PASS=16 WARN=0 ERROR=0 SKIP=0` (`docs/evidence/foundations/02_build_with_dim_customers.txt`):
2 views, 1 snapshot, 2 tables, 1 incremental model and 10 tests.