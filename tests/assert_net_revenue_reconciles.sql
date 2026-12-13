-- Reconciliation: total net revenue must match between the order-level
-- and item-level facts. A mismatch means a join or filter dropped rows.

with order_level as (
    select sum(net_revenue) as net_revenue
    from {{ ref('fct_orders') }}
),

item_level as (
    select sum(net_revenue) as net_revenue
    from {{ ref('fct_order_items') }}
    where order_id in (select order_id from {{ ref('fct_orders') }})
)

select
    order_level.net_revenue as order_level_net_revenue,
    item_level.net_revenue as item_level_net_revenue
from order_level
cross join item_level
where abs(coalesce(order_level.net_revenue, 0) - coalesce(item_level.net_revenue, 0)) > 0.01
