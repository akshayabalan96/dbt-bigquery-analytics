with source as (
    select * from {{ source('thelook', 'products') }}
),

renamed as (
    select
        id as product_id,
        name as product_name,
        brand,
        category,
        department,
        sku,
        cast(cost as numeric) as unit_cost,
        cast(retail_price as numeric) as retail_price,
        distribution_center_id
    from source
)

select * from renamed
