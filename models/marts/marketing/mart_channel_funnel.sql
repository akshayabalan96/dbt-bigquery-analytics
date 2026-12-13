-- Grain: one row per session date and traffic source.
-- Conversion rates for each step of the web funnel.

with sessions as (
    select * from {{ ref('int_sessions__funnel') }}
),

daily as (
    select
        date(session_started_at) as session_date,
        traffic_source,
        count(*) as sessions,
        countif(customer_id is not null) as identified_sessions,
        countif(viewed_product) as product_view_sessions,
        countif(added_to_cart) as cart_sessions,
        countif(purchased) as purchase_sessions,
        avg(session_duration_seconds) as avg_session_duration_seconds
    from sessions
    group by session_date, traffic_source
)

select
    *,
    safe_divide(product_view_sessions, sessions) as product_view_rate,
    safe_divide(cart_sessions, product_view_sessions) as view_to_cart_rate,
    safe_divide(purchase_sessions, cart_sessions) as cart_to_purchase_rate,
    safe_divide(purchase_sessions, sessions) as session_conversion_rate
from daily
