-- Gold must have the same number of lines and the same money as Silver.
select s.lines as silver_lines, g.lines as gold_lines,
       s.amount as silver_amount, g.amount as gold_amount
from (select count(*) as lines, coalesce(sum(line_amount_gbp), 0) as amount
      from {{ ref('stg_orders') }}) as s
cross join (select count(*) as lines, coalesce(sum(amount_gbp), 0) as amount
            from {{ ref('fact_sales') }}) as g
where s.lines <> g.lines
   or s.amount <> g.amount
