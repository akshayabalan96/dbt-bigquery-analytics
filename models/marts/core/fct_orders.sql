{{
    config(
        partition_by={'field': 'order_date', 'data_type': 'date', 'granularity': 'month'},
        cluster_by=['customer_id']
    )
}}

-- Grain: one row per order. Contract enforced (see _core__models.yml).

with orders as (
    select * from {{ ref('stg_thelook__orders') }}
),

order_items as (
    select * from {{ ref('int_order_items__enriched') }}
),

item_totals as (
    select
        order_id,
        count(*) as line_item_count,
        sum(sale_price) as gross_merchandise_value,
        sum(net_revenue) as net_revenue,
        sum(unit_cost) as total_cost,
        sum(case when not is_refunded_or_cancelled then gross_margin else 0 end) as gross_margin,
        countif(item_status = 'returned') as returned_item_count
    from order_items
    group by order_id
),

joined as (
    select
        orders.order_id,
        orders.customer_id,
        orders.order_status,
        orders.ordered_at,
        date(orders.ordered_at) as order_date,
        orders.shipped_at,
        orders.delivered_at,
        orders.returned_at,
        orders.item_count,
        coalesce(item_totals.line_item_count, 0) as line_item_count,
        coalesce(item_totals.gross_merchandise_value, 0) as gross_merchandise_value,
        coalesce(item_totals.net_revenue, 0) as net_revenue,
        coalesce(item_totals.total_cost, 0) as total_cost,
        coalesce(item_totals.gross_margin, 0) as gross_margin,
        coalesce(item_totals.returned_item_count, 0) as returned_item_count,
        date_diff(date(orders.shipped_at), date(orders.ordered_at), day) as days_to_ship,
        date_diff(date(orders.delivered_at), date(orders.ordered_at), day) as days_to_deliver,
        row_number() over (
            partition by orders.customer_id
            order by orders.ordered_at, orders.order_id
        ) as customer_order_number
    from orders
    left join item_totals
        on orders.order_id = item_totals.order_id
)

select
    cast(order_id as int64) as order_id,
    cast(customer_id as int64) as customer_id,
    cast(order_status as string) as order_status,
    cast(ordered_at as timestamp) as ordered_at,
    cast(order_date as date) as order_date,
    cast(shipped_at as timestamp) as shipped_at,
    cast(delivered_at as timestamp) as delivered_at,
    cast(returned_at as timestamp) as returned_at,
    cast(item_count as int64) as item_count,
    cast(line_item_count as int64) as line_item_count,
    cast(gross_merchandise_value as numeric) as gross_merchandise_value,
    cast(net_revenue as numeric) as net_revenue,
    cast(total_cost as numeric) as total_cost,
    cast(gross_margin as numeric) as gross_margin,
    cast(returned_item_count as int64) as returned_item_count,
    cast(days_to_ship as int64) as days_to_ship,
    cast(days_to_deliver as int64) as days_to_deliver,
    cast(customer_order_number as int64) as customer_order_number,
    customer_order_number = 1 as is_first_order
from joined
