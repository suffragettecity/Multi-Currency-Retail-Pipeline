-- Chart: Line. X: month, Y: net_sales
-- The last month is low because the data stops on 9 December 2011.
SELECT date_trunc('month', order_date)::date AS month,
       sum(CASE {{currency}}
               WHEN 'USD' THEN net_sales_usd
               WHEN 'EUR' THEN net_sales_eur
               WHEN 'AED' THEN net_sales_aed
               ELSE net_sales_gbp
           END) AS net_sales
FROM gold.daily_sales
GROUP BY 1
ORDER BY 1
