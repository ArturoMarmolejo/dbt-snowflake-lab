# dbt on Snowflake: incremental models, snapshots and data tests

A small, reproducible dbt project on Snowflake (dbt Core 1.12, `dbt-snowflake` 1.12) that shows
how to process only new data correctly, keep the history of changing records, and fail fast on bad data.

Source data: two raw tables (`customers`, `orders`) in `DBT_LAB.RAW`. dbt output goes to `DBT_LAB.ANALYTICS`.

**dbt foundations challenge (branch `feature/foundations`):** see [docs/FOUNDATIONS_NOTES.md](docs/FOUNDATIONS_NOTES.md) and `docs/evidence/foundations/`.

## Project layout

| Path | Purpose |
|---|---|
| `setup/01_snowflake_setup.sql` | Creates the XSMALL warehouse (auto-suspend 60 s), database, schemas and sample raw data |
| `models/staging/` | `sources.yml`, `stg_orders`, `stg_customers` (views) |
| `models/marts/fct_orders.sql` | Incremental model (merge on `order_id`, 3-hour lookback) |
| `models/marts/customer_order_summary.sql` | Downstream table that depends on `fct_orders` |
| `snapshots/customers_snapshot.sql` | SCD2 history of customers, timestamp strategy |
| `models/schema.yml` | Generic tests: unique, not_null, accepted_values, relationships |
| `tests/assert_no_negative_amounts.sql` | Singular test for a business rule |
| `docs/evidence/` | Raw command output for every claim below |

## Evidence by finding

| # | Expected finding | Evidence |
|---|---|---|
| 1 | Incremental model with `unique_key` and `is_incremental()` filter with a lookback window; compiled SQL of first and incremental run | `01_compiled_first_run.sql` (no filter), `02_compiled_incremental_run.sql` (filter present), `04_lookback_and_full_refresh.txt` |
| 2 | Rerun creates no duplicates; `on_schema_change` explained | `03_rerun_no_duplicates.txt`, `05_on_schema_change.txt` |
| 3 | Snapshot with timestamp strategy; both versions with `dbt_valid_from` / `dbt_valid_to` | `06_snapshot_first.txt`, `07_snapshot_second.txt` |
| 4 | Generic tests and one singular business-rule test | `models/schema.yml`, `tests/assert_no_negative_amounts.sql`, `08_build_all_pass.txt` |
| 5 | `dbt build` with a deliberate failure and skipped downstream models | `09_build_failing_test_skips_downstream.txt`, `10_build_green_again.txt` |

## 1. Incremental model

```sql
{{ config(materialized='incremental', unique_key='order_id',
          incremental_strategy='merge', on_schema_change='append_new_columns') }}
select order_id, customer_id, amount, status, updated_at, 'USD' as currency
from {{ ref('stg_orders') }}
{% if is_incremental() %}
  where updated_at >= (select dateadd('hour', -3, max(updated_at)) from {{ this }})
{% endif %}
```

- First run: no `where` filter (the table does not exist yet), 6 rows loaded.
- Incremental run: the compiled SQL contains the filter. Two new orders and one changed order
  (103 became `shipped`) were merged: 8 rows, 8 distinct orders.
- The **lookback window** re-reads the 3 hours before the newest loaded row, so rows that arrive
  slightly late are still caught. Order 109 (7:30, inside the window) was loaded by the next incremental run.
- **Limit:** order 110 (older than the window) was missed by the incremental run. A
  `--full-refresh` recovered it (10 rows, 10 distinct orders). The window length is a trade-off:
  longer catches more late data but re-reads more.

## 2. Idempotency and `on_schema_change`

Running the model twice more with no source change left the table identical:
8 rows, 8 distinct orders, total amount 355.74 before and after. The lookback re-reads a few
rows each time, but the merge matches them on `order_id`, so nothing is inserted twice.

`on_schema_change` controls what happens when the model's columns change:

| Value | Behaviour |
|---|---|
| `ignore` (default) | New column is ignored; the table keeps its old shape |
| `fail` | The run stops with an error |
| `append_new_columns` | New columns are added; existing columns are never dropped |
| `sync_all_columns` | New columns added and removed ones dropped |

With `append_new_columns`, adding `currency` created the column without rebuilding the table.
Only rows rewritten by that run got `USD`; the 6 older rows stayed `NULL` until a full refresh.

## 3. Snapshot (timestamp strategy)

`customers_snapshot` watches `updated_at`. After changing customer 2 from Boston to Chicago
(and moving `updated_at`), the second `dbt snapshot` produced two versions:

| city | dbt_valid_from | dbt_valid_to |
|---|---|---|
| Boston | 2026-12-01 09:00:00 | 2026-12-02 10:00:00 |
| Chicago | 2026-12-02 10:00:00 | (empty = current) |

Totals: 6 versions, 5 current. A first attempt before the source change produced no new version
(`SUCCESS 0`), which shows the snapshot only records real changes.
**Limit:** the timestamp strategy trusts `updated_at`; a change that does not move that column is invisible.
The `check` strategy compares column values instead.

## 4. Tests

- Generic (`models/schema.yml`): `unique` and `not_null` on keys, `accepted_values` on `status`,
  `relationships` from `fct_orders.customer_id` to `stg_customers.customer_id`.
- Singular: `tests/assert_no_negative_amounts.sql` returns any order with `amount < 0`; it passes when it returns no rows.

## 5. How `dbt build` protects downstream models

`dbt build` runs each model, then its tests, in dependency order. If a test fails, everything
downstream of the tested model is skipped. The quality gate sits on the staging view `stg_orders`,
so bad rows never reach the mart.

With a negative-amount order (111) in the source:

```
FAIL 1 assert_no_negative_amounts
SKIP relation ANALYTICS.fct_orders, its 5 tests, and customer_order_summary
Done. PASS=7 WARN=0 ERROR=1 SKIP=7 TOTAL=15
```

`fct_orders` still had 10 rows and did not contain order 111. The independent snapshot still ran.
After deleting the bad row, `dbt build` finished with `PASS=15 ERROR=0 SKIP=0`.

## Notes and limits

- dbt's `SUCCESS n` row figure for merges was not consistent from run to run, so evidence uses
  table counts, not that number.
- Hard deletes in the source are not seen by either the incremental model or the snapshot.
- Lab setup: role `ACCOUNTADMIN` and key-pair login; the private key stays outside the repo.
  A real project would use a narrower role.

## Reproduce

1. Run `setup/01_snowflake_setup.sql` in a Snowsight worksheet.
2. Create `~/.dbt/profiles.yml` (profile name `dbt_snowflake_lab`) with your own account, user and key path.
3. `pip install dbt-snowflake` (Python 3.12), then `dbt debug`, `dbt build`.