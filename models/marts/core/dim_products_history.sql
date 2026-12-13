{{ config(enabled=env_var('DBT_BQ_SANDBOX', 'false') | lower != 'true') }}

-- SCD Type 2 view of products built from snap_products.
-- Join facts on product_id and ordered_at between valid_from and valid_to
-- to get the cost and price that applied at the time of the order.

select
    product_id,
    product_name,
    brand,
    category,
    department,
    unit_cost,
    retail_price,
    dbt_valid_from as valid_from,
    coalesce(dbt_valid_to, timestamp '9999-12-31') as valid_to,
    dbt_valid_to is null as is_current,
    dbt_scd_id as product_version_id
from {{ ref('snap_products') }}
