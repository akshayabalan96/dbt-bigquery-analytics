-- Grain: one row per order date. Daily KPIs for the finance dashboard.

with orders as (
    select * from {{ ref('fct_orders') }}
),

daily as (
    select
        order_date,
        count(*) as orders,
        countif(order_status != 'cancelled') as fulfilled_orders,
        count(distinct customer_id) as ordering_customers,
        countif(is_first_order) as new_customer_orders,
        sum(gross_merchandise_value) as gross_merchandise_value,
        sum(net_revenue) as net_revenue,
        sum(gross_margin) as gross_margin,
        sum(line_item_count) as items_sold,
        sum(returned_item_count) as items_returned
    from orders
    group by order_date
)

select
    *,
    safe_divide(net_revenue, fulfilled_orders) as average_order_value,
    safe_divide(gross_margin, net_revenue) as gross_margin_pct,
    safe_divide(items_returned, items_sold) as item_return_rate
from daily
