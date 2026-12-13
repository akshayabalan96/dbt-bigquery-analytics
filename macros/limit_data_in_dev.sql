{#
    Cost guard: outside prod, only read the most recent N days of a large source.
    Usage: where true {{ limit_data_in_dev('created_at') }}
#}
{% macro limit_data_in_dev(timestamp_column, days=none) -%}
    {%- set lookback = days if days is not none else var('dev_lookback_days') -%}
    {%- if target.name != 'prod' -%}
        and {{ timestamp_column }} >= timestamp_sub(current_timestamp(), interval {{ lookback }} day)
    {%- endif -%}
{%- endmacro %}
