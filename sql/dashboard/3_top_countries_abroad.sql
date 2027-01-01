-- Chart: Row. Y: country_name, X: net_sales
-- The UK is left out because it is so large that it hides the others.
SELECT country_name,
       sum(CASE {{currency}}
               WHEN 'USD' THEN net_sales_usd
               WHEN 'EUR' THEN net_sales_eur
               WHEN 'AED' THEN net_sales_aed
               ELSE net_sales_gbp
           END) AS net_sales
FROM gold.daily_sales
WHERE country_name <> 'United Kingdom'
GROUP BY country_name
ORDER BY net_sales DESC
LIMIT 10
