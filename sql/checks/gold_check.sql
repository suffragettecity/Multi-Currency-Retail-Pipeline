-- 1. Where the money is, using the revenue rule
SELECT revenue_type, COUNT(*) AS lines, ROUND(SUM(amount_gbp), 2) AS amount_gbp
FROM gold.fact_sales
GROUP BY revenue_type
ORDER BY lines DESC;

-- 2. Codes that are not counted as a product, checking if anything here is a real product
SELECT p.product_key, p.product_name, COUNT(*) AS lines,
    ROUND(SUM(f.amount_gbp), 2) AS amount_gbp
FROM gold.fact_sales AS f
JOIN gold.dim_product AS p USING (product_key)
WHERE NOT p.is_product
GROUP BY p.product_key, p.product_name
ORDER BY lines DESC;

-- 3. Net product sales per day in every currency
SELECT order_date, sum(orders) AS orders,
       sum(net_sales_gbp) AS gbp, sum(net_sales_usd) AS usd,
       sum(net_sales_eur) AS eur, sum(net_sales_aed) AS aed
FROM gold.daily_sales
GROUP BY order_date
ORDER BY order_date;

-- 4. Top 5 countries
SELECT country_name, sum(orders) AS orders, sum(net_sales_gbp) AS net_sales_gbp
FROM gold.daily_sales
GROUP BY country_name
ORDER BY net_sales_gbp DESC
LIMIT 5;
