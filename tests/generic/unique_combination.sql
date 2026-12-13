{#
    Model-level test: fails when a combination of columns is not unique.
    Nulls are treated as values, so (null, 'x') twice also fails.
#}
{% test unique_combination(model, columns) %}

select
    {{ columns | join(', ') }},
    count(*) as row_count
from {{ model }}
group by {{ columns | join(', ') }}
having count(*) > 1

{% endtest %}
