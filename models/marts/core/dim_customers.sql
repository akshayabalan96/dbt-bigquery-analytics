-- Grain: one row per customer, with lifetime order metrics and a value segment.
-- Contract enforced (see _core__models.yml).

with customers as (
    select * from {{ ref('stg_thelook__users') }}
),

orders as (
    select * from {{ ref('fct_orders') }}
    where order_status != 'cancelled'
),

customer_orders as (
    select
        customer_id,
        min(ordered_at) as first_order_at,
        max(ordered_at) as most_recent_order_at,
        count(*) as lifetime_orders,
        sum(net_revenue) as lifetime_net_revenue,
        sum(gross_margin) as lifetime_gross_margin
    from orders
    group by customer_id
),

joined as (
    select
        customers.customer_id,
        customers.email_hash,
        customers.age,
        customers.gender,
        customers.city,
        customers.state,
        customers.country,
        customers.acquisition_channel,
        customers.signed_up_at,
        customer_orders.first_order_at,
        customer_orders.most_recent_order_at,
        coalesce(customer_orders.lifetime_orders, 0) as lifetime_orders,
        coalesce(customer_orders.lifetime_net_revenue, 0) as lifetime_net_revenue,
        coalesce(customer_orders.lifetime_gross_margin, 0) as lifetime_gross_margin
    from customers
    left join customer_orders
        on customers.customer_id = customer_orders.customer_id
)

select
    cast(customer_id as int64) as customer_id,
    cast(email_hash as string) as email_hash,
    cast(age as int64) as age,
    cast(gender as string) as gender,
    cast(city as string) as city,
    cast(state as string) as state,
    cast(country as string) as country,
    cast(acquisition_channel as string) as acquisition_channel,
    cast(signed_up_at as timestamp) as signed_up_at,
    cast(first_order_at as timestamp) as first_order_at,
    cast(most_recent_order_at as timestamp) as most_recent_order_at,
    cast(lifetime_orders as int64) as lifetime_orders,
    cast(lifetime_net_revenue as numeric) as lifetime_net_revenue,
    cast(lifetime_gross_margin as numeric) as lifetime_gross_margin,
    cast(
        case
            when lifetime_orders = 0 then 'prospect'
            when lifetime_net_revenue >= {{ var('high_value_customer_threshold', 500) }} then 'high_value'
            when lifetime_orders = 1 then 'one_time'
            else 'repeat'
        end as string
    ) as customer_segment
from joined
