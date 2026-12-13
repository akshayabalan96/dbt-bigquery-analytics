{#
    Fails when a timestamp is earlier than the one it should follow,
    for example delivered_at before shipped_at. Nulls are ignored.
#}
{% test not_before(model, column_name, earlier_column) %}

select
    {{ column_name }},
    {{ earlier_column }}
from {{ model }}
where {{ column_name }} is not null
    and {{ earlier_column }} is not null
    and {{ column_name }} < {{ earlier_column }}

{% endtest %}
