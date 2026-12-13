-- Grain: one row per calendar day from var('start_date') to one year ahead.

with date_spine as (
    {{ dbt.date_spine(
        datepart="day",
        start_date="cast('" ~ var('start_date') ~ "' as date)",
        end_date="date_add(current_date(), interval 1 year)"
    ) }}
),

days as (
    -- date_spine returns DATETIME on BigQuery, so normalise to DATE first
    select cast(date_day as date) as date_day
    from date_spine
)

select
    date_day,
    extract(year from date_day) as calendar_year,
    extract(quarter from date_day) as calendar_quarter,
    extract(month from date_day) as calendar_month,
    format_date('%B', date_day) as month_name,
    date_trunc(date_day, isoweek) as week_start_date,
    extract(dayofweek from date_day) as day_of_week,
    format_date('%A', date_day) as day_name,
    extract(dayofweek from date_day) in (1, 7) as is_weekend
from days
