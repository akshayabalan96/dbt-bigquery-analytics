-- Adds product attributes and item-level margin to every order item.

with order_items as (
    select * from {{ ref('stg_thelook__order_items') }}
),

products as (
    select * from {{ ref('stg_thelook__products') }}
),

distribution_centers as (
    select * from {{ ref('stg_thelook__distribution_centers') }}
),

enriched as (
    select
        order_items.order_item_id,
        order_items.order_id,
        order_items.customer_id,
        order_items.product_id,
        products.distribution_center_id,
        distribution_centers.distribution_center_name,
        products.category,
        products.department,
        products.brand,
        order_items.item_status,
        order_items.ordered_at,
        order_items.shipped_at,
        order_items.delivered_at,
        order_items.returned_at,
        order_items.sale_price,
        products.unit_cost,
        order_items.sale_price - products.unit_cost as gross_margin,
        order_items.item_status in ('returned', 'cancelled') as is_refunded_or_cancelled,
        -- Net revenue only counts items that were not cancelled or returned
        case
            when order_items.item_status in ('returned', 'cancelled') then 0
            else order_items.sale_price
        end as net_revenue
    from order_items
    left join products
        on order_items.product_id = products.product_id
    left join distribution_centers
        on products.distribution_center_id = distribution_centers.distribution_center_id
)

select * from enriched
