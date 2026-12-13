-- Rolls clickstream events up to one row per session with funnel-step flags.

with events as (
    select * from {{ ref('stg_thelook__events') }}
),

sessions as (
    select
        session_id,
        max(customer_id) as customer_id,
        min(event_at) as session_started_at,
        max(event_at) as session_ended_at,
        -- Attribute the session to the traffic source of its first event
        array_agg(traffic_source order by sequence_number limit 1)[safe_offset(0)] as traffic_source,
        array_agg(browser order by sequence_number limit 1)[safe_offset(0)] as browser,
        count(*) as event_count,
        countif(event_type = 'product') > 0 as viewed_product,
        countif(event_type = 'cart') > 0 as added_to_cart,
        countif(event_type = 'purchase') > 0 as purchased
    from events
    group by session_id
)

select
    *,
    timestamp_diff(session_ended_at, session_started_at, second) as session_duration_seconds
from sessions
