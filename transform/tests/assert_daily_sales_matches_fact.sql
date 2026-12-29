-- For each day, the report must add up to the fact table.
-- Up to 1 pound of difference is allowed because the report is rounded.
select f.date_key, f.amount as fact_amount, d.amount as report_amount
from (select date_key, sum(amount_gbp) as amount
      from {{ ref('fact_sales') }} group by date_key) as f
left join (select order_date, sum(net_sales_gbp + non_product_gbp) as amount
           from {{ ref('daily_sales') }} group by order_date) as d
    on d.order_date = f.date_key
where d.amount is null
   or abs(f.amount - d.amount) > 1
