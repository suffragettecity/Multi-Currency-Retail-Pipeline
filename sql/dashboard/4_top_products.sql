-- Chart: Row. Y: product_name, X: net_sales
-- Sales minus returns, so a huge order that was cancelled doesn't win.
SELECT p.product_name,
       sum(CASE {{currency}}
               WHEN 'USD' THEN f.amount_usd
               WHEN 'EUR' THEN f.amount_eur
               WHEN 'AED' THEN f.amount_aed
               ELSE f.amount_gbp
           END) AS net_sales
FROM gold.fact_sales AS f
JOIN gold.dim_product AS p USING (product_key)
WHERE f.revenue_type IN ('product_sale', 'product_return')
GROUP BY p.product_key, p.product_name
ORDER BY net_sales DESC
LIMIT 10
