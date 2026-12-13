# dbt + BigQuery analytics: theLook eCommerce

[![dbt CI](https://github.com/akshayabalan96/dbt-bigquery-analytics/actions/workflows/ci.yml/badge.svg)](https://github.com/akshayabalan96/dbt-bigquery-analytics/actions/workflows/ci.yml)

An end-to-end analytics engineering project on Google's public **theLook eCommerce** dataset in BigQuery. It turns raw orders, products, users and clickstream events into a tested, documented **star schema** and business-ready marts.

It mirrors the patterns I use in production data work: layered dbt models, incremental facts, SCD Type 2 history, data contracts, reconciliation tests, PII handling, cost guards and CI on every pull request.

## Architecture

```mermaid
flowchart LR
    subgraph src["Sources: bigquery-public-data.thelook_ecommerce"]
        users[(users)]
        orders[(orders)]
        order_items[(order_items)]
        products[(products)]
        dcs[(distribution_centers)]
        events[(events)]
    end

    subgraph stg["Staging (views)"]
        stg_users[stg_thelook__users]
        stg_orders[stg_thelook__orders]
        stg_items[stg_thelook__order_items]
        stg_products[stg_thelook__products]
        stg_dcs[stg_thelook__distribution_centers]
        stg_events[stg_thelook__events]
    end

    subgraph int["Intermediate (views)"]
        int_items[int_order_items__enriched]
        int_sessions[int_sessions__funnel]
    end

    snap[[snap_products<br/>SCD2 snapshot]]

    subgraph core["Marts: core star schema"]
        fct_orders{{fct_orders}}
        fct_items{{fct_order_items<br/>incremental}}
        dim_customers[dim_customers]
        dim_products[dim_products]
        dim_hist[dim_products_history]
        dim_date[dim_date]
    end

    subgraph biz["Marts: business"]
        rev[mart_daily_revenue]
        funnel[mart_channel_funnel]
    end

    users --> stg_users
    orders --> stg_orders
    order_items --> stg_items
    products --> stg_products
    dcs --> stg_dcs
    events --> stg_events

    stg_items --> int_items
    stg_products --> int_items
    stg_dcs --> int_items
    stg_events --> int_sessions
    stg_products --> snap --> dim_hist

    stg_orders --> fct_orders
    int_items --> fct_orders
    int_items --> fct_items
    stg_users --> dim_customers
    fct_orders --> dim_customers
    stg_products --> dim_products
    stg_dcs --> dim_products

    fct_orders --> rev
    int_sessions --> funnel
```

## Models

| Layer | Model | Grain | Notes |
|---|---|---|---|
| Staging | `stg_thelook__*` (6) | One row per source row | Renaming, typing, PII removal. Views. |
| Intermediate | `int_order_items__enriched` | Order item | Product attributes, gross margin, net revenue |
| Intermediate | `int_sessions__funnel` | Web session | Funnel-step flags, first-touch traffic source |
| Core | `fct_orders` | Order | **Contract enforced**, partitioned by month |
| Core | `fct_order_items` | Order item | **Incremental merge** with a lookback window, partitioned by day, clustered |
| Core | `dim_customers` | Customer | **Contract enforced**, lifetime metrics, value segment |
| Core | `dim_products` | Product | Current cost, price and list margin |
| Core | `dim_products_history` | Product version | **SCD Type 2** from `snap_products` |
| Core | `dim_date` | Day | Calendar dimension |
| Finance | `mart_daily_revenue` | Day | GMV, net revenue, margin, AOV, return rate |
| Marketing | `mart_channel_funnel` | Day x traffic source | View, cart and purchase conversion rates |

## Testing strategy

| Type | Where | What it catches |
|---|---|---|
| Generic tests | Every primary key and key column | Duplicates, nulls, broken foreign keys, unexpected statuses |
| Custom generic tests | `tests/generic/` | Negative amounts (`non_negative`), out-of-order timestamps (`not_before`), duplicate composite keys (`unique_combination`) |
| Reconciliation tests | `tests/assert_*.sql` | Net revenue matches between order and item facts; header item count matches line items |
| Unit tests | `_core__models.yml` | Customer segmentation boundaries; returns and cancellations excluded from net revenue and margin |
| Data contracts | `fct_orders`, `dim_customers` | Column or type changes fail the build instead of breaking dashboards |
| Source freshness | `_thelook__sources.yml` | Stale upstream loads |

## Design decisions

- **Incremental with a lookback window.** Order items change status after the order is placed (shipped → delivered → returned). `fct_order_items` re-merges the last `incremental_lookback_days` days on every run, so late updates are captured without full refreshes.
- **Partitioning and clustering.** Facts are partitioned by order date and clustered by the most common filter and join keys, so dashboards scan only the partitions they need.
- **Cost guards.** Every profile target sets `maximum_bytes_billed`. Outside prod, the `limit_data_in_dev` macro reads only the most recent 90 days of large sources.
- **PII handling.** Names, street addresses, coordinates and IP addresses are dropped in staging. Email is kept only as a SHA-256 hash, so it still works as a join key.
- **Environment-aware schemas.** `generate_schema_name` writes clean dataset names in prod and prefixes them per developer or per pull request elsewhere, so CI runs never collide.
- **Column-level docs persisted to BigQuery.** `persist_docs` pushes model and column descriptions into BigQuery, so analysts see them in the console.
- **Exposures.** The finance and marketing dashboards are declared as exposures, so lineage shows which dashboards a model change would affect.

## Running it

Requirements: Python 3.10+ and a GCP project with BigQuery enabled. The source dataset is public, so you are only billed for the queries you run.

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

gcloud auth application-default login
export GCP_PROJECT=<your-project-id>
export DBT_PROFILES_DIR=./profiles

dbt debug                    # check the connection
dbt build                    # snapshots, models, data tests and unit tests in DAG order
dbt docs generate && dbt docs serve
```

## Running for free on the BigQuery sandbox

The [BigQuery sandbox](https://cloud.google.com/bigquery/docs/sandbox) needs no billing account, but it has no DML, so `MERGE` is unavailable. Set `DBT_BQ_SANDBOX=true` and the project adapts:

- `fct_order_items` builds as a full table instead of an incremental merge
- `snap_products` and `dim_products_history` are switched off

Everything else, including contracts, unit tests and reconciliation tests, runs unchanged. CI uses sandbox mode by default; set the repository variable `DBT_BQ_SANDBOX=false` once the project has billing.

```bash
export DBT_BQ_SANDBOX=true
dbt build
```

## CI setup

The workflow in `.github/workflows/ci.yml` runs on every pull request and every push to `main`:

1. **Lint and parse** (always runs): `sqlfluff lint`, then `dbt parse`.
2. **Build and test on BigQuery** (runs once secrets are set): source freshness, `dbt build` into a dataset unique to the PR, docs generation, then cleanup of the CI datasets.

To turn on the BigQuery job, add two repository secrets under **Settings → Secrets and variables → Actions**:

| Secret | Value |
|---|---|
| `GCP_PROJECT` | Your GCP project id |
| `GCP_SA_KEY` | JSON key for a service account with **BigQuery Data Editor** and **BigQuery Job User** on that project |

## Project layout

```
models/
  staging/thelook/      sources, staging models, source and staging tests
  intermediate/         enrichment and session rollups
  marts/core/           star schema, contracts, unit tests
  marts/finance/        revenue KPIs and exposure
  marts/marketing/      funnel KPIs and exposure
snapshots/              SCD Type 2 product history
macros/                 schema naming and dev cost guard
tests/                  reconciliation tests and custom generic tests
profiles/               dev, ci and prod targets
```
