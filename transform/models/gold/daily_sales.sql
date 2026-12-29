-- Ready-made report: product sales and returns per day and country.
-- Returns are negative, so gross + returns = net.

with totals as (

    select
        f.date_key                                                              as order_date,
        c.country_name,
        count(distinct f.invoice) filter (where revenue_type = 'product_sale')  as orders,
        coalesce(sum(quantity)    filter (where revenue_type = 'product_sale'), 0)   as units_sold,
        coalesce(sum(amount_gbp)  filter (where revenue_type = 'product_sale'), 0)   as gross_sales_gbp,
        coalesce(sum(amount_gbp)  filter (where revenue_type = 'product_return'), 0) as returns_gbp,
        coalesce(sum(amount_gbp)  filter (where revenue_type = 'non_product'), 0)    as non_product_gbp,
        coalesce(sum(amount_usd)  filter (where revenue_type in ('product_sale', 'product_return')), 0) as net_sales_usd,
        coalesce(sum(amount_eur)  filter (where revenue_type in ('product_sale', 'product_return')), 0) as net_sales_eur,
        coalesce(sum(amount_aed)  filter (where revenue_type in ('product_sale', 'product_return')), 0) as net_sales_aed
    from {{ ref('fact_sales') }} as f
    join {{ ref('dim_country') }} as c using (country_key)
    group by f.date_key, c.country_name

)

select
    order_date,
    country_name,
    orders,
    units_sold,
    round(gross_sales_gbp, 2)                 as gross_sales_gbp,
    round(returns_gbp, 2)                     as returns_gbp,
    round(gross_sales_gbp + returns_gbp, 2)   as net_sales_gbp,
    round(net_sales_usd, 2)                   as net_sales_usd,
    round(net_sales_eur, 2)                   as net_sales_eur,
    round(net_sales_aed, 2)                   as net_sales_aed,
    round(non_product_gbp, 2)                 as non_product_gbp
from totals
