-- Reconciliation: the item count on the order header should match
-- the number of order_items rows. Warn rather than fail, since the
-- dev data window can cut an order off from some of its items.

{{ config(severity='warn') }}

select
    order_id,
    item_count,
    line_item_count
from {{ ref('fct_orders') }}
where item_count != line_item_count
