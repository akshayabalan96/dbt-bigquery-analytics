-- ip_address is dropped as PII. customer_id is null for anonymous visitors.

with source as (
    select * from {{ source('thelook', 'events') }}
    where true {{ limit_data_in_dev('created_at') }}
),

renamed as (
    select
        id as event_id,
        session_id,
        sequence_number,
        user_id as customer_id,
        lower(event_type) as event_type,
        lower(traffic_source) as traffic_source,
        browser,
        uri,
        created_at as event_at
    from source
)

select * from renamed
