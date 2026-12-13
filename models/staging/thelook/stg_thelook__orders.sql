with source as (
    select * from {{ source('thelook', 'orders') }}
    where true {{ limit_data_in_dev('created_at') }}
),

renamed as (
    select
        order_id,
        user_id as customer_id,
        lower(status) as order_status,
        num_of_item as item_count,
        created_at as ordered_at,
        shipped_at,
        delivered_at,
        returned_at
    from source
)

select * from renamed
