-- Chart: Line. X: month, Y: return_rate_percent
-- Uses pounds only: a percentage doesn't need a currency filter.
SELECT date_trunc('month', order_date)::date AS month,
       round(-100 * sum(returns_gbp) / nullif(sum(gross_sales_gbp), 0), 2)
           AS return_rate_percent
FROM gold.daily_sales
GROUP BY 1
ORDER BY 1
