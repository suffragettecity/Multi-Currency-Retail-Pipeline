-- Chart: Number
SELECT sum(CASE {{currency}}
               WHEN 'USD' THEN net_sales_usd
               WHEN 'EUR' THEN net_sales_eur
               WHEN 'AED' THEN net_sales_aed
               ELSE net_sales_gbp
           END) AS net_sales
FROM gold.daily_sales
