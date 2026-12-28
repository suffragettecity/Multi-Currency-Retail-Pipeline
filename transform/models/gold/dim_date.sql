-- one row per calendar day, including days without sales

with bounds as (

    select 
        least(o.first_day, r.first_day)             as first_day,
        greatest(o.last_day, r.last_day)            as last_day
    from (select min(order_date) as first_day, max(order_date) as last_day
          from {{ ref('stg_order') }}) from o
    cross join (select min(rate_date) as first_day, max(rate_date) as last_day
                from {{ ref('stg_exchange_rates') }}) as r
        
)

select 
    d::date                             as date_key,
    extract(year from d)::integer       as year,
    extract(quarter from d)::integer    as quarter,
    extract(month from d)::integer      as month,
    to_char(d, 'FMMonth')               as month_name,
    date_trunc('month', d)::date        as month_start,
    date_trunc('week', d)::date         as week_start,
    to_char(d, 'FMDay')                 as day_name,
    extract(isodow from d) in (6, 7)    as is_weekend
from bounds
cross join lateral generate_series(
first_day::timestamp, last_day::timestamp, interval '1 day') as d