-- Grain: one row per product, current attributes only.
-- For point-in-time cost and price, use dim_products_history.

with products as (
    select * from {{ ref('stg_thelook__products') }}
),

distribution_centers as (
    select * from {{ ref('stg_thelook__distribution_centers') }}
)

select
    products.product_id,
    products.product_name,
    products.brand,
    products.category,
    products.department,
    products.sku,
    products.unit_cost,
    products.retail_price,
    products.retail_price - products.unit_cost as list_margin,
    safe_divide(products.retail_price - products.unit_cost, products.retail_price) as list_margin_pct,
    products.distribution_center_id,
    distribution_centers.distribution_center_name
from products
left join distribution_centers
    on products.distribution_center_id = distribution_centers.distribution_center_id
