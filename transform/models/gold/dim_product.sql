-- One row per product code. The same code can have several descriptions, so
-- pick the one used most often, looking at real sales first.

with descriptions as (

    select
        stock_code,
        description,
        row_number() over (
            partition by stock_code
            order by
                (description is not null) desc,
                bool_or(line_type = 'sale') desc,
                count(*) desc,
                description
        ) as choice
    from {{ ref('stg_orders') }}
    group by stock_code, description

),

products as (

    select stock_code, bool_or(is_product) as is_product
    from {{ ref('stg_orders') }}
    group by stock_code

)

select
    p.stock_code                                as product_key,
    coalesce(d.description, 'No description')   as product_name,
    p.is_product
from products as p
join descriptions as d
    on d.stock_code = p.stock_code
    and d.choice = 1
