-- PII handling: names, street address and coordinates are dropped;
-- email is kept only as a SHA-256 hash so it can still be used as a join key.

with source as (
    select * from {{ source('thelook', 'users') }}
),

renamed as (
    select
        id as customer_id,
        to_hex(sha256(lower(trim(email)))) as email_hash,
        age,
        lower(gender) as gender,
        city,
        state,
        country,
        lower(traffic_source) as acquisition_channel,
        created_at as signed_up_at
    from source
)

select * from renamed
