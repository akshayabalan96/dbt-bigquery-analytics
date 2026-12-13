{{
    config(
        materialized='table' if env_var('DBT_BQ_SANDBOX', 'false') | lower == 'true' else 'incremental',
        incremental_strategy='merge',
        unique_key='order_item_id',
        on_schema_change='append_new_columns',
        partition_by={'field': 'ordered_at', 'data_type': 'timestamp', 'granularity': 'day'},
        cluster_by=['product_id', 'customer_id']
    )
}}

-- Grain: one row per order item.
-- Item status keeps changing after the order is placed (shipped, delivered, returned),
-- so each incremental run re-merges a trailing window instead of only new rows.

with order_items as (
    select * from {{ ref('int_order_items__enriched') }}

    {% if is_incremental() %}
        where ordered_at >= (
            select timestamp_sub(max(ordered_at), interval {{ var('incremental_lookback_days') }} day)
            from {{ this }}
        )
    {% endif %}
)

select
    order_item_id,
    order_id,
    customer_id,
    product_id,
    distribution_center_id,
    item_status,
    ordered_at,
    date(ordered_at) as order_date,
    shipped_at,
    delivered_at,
    returned_at,
    sale_price,
    unit_cost,
    gross_margin,
    net_revenue,
    is_refunded_or_cancelled,
    current_timestamp() as dbt_loaded_at
from order_items
