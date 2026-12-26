-- 1. Bronze and Silver side by side for each day
SELECT order_date, b.bronze_rows, count(*) AS silver_rows
FROM silver.stg_orders AS s
JOIN (SELECT batch_date, count(*) AS bronze_rows
      FROM bronze.orders_raw GROUP BY batch_date) AS b
  ON b.batch_date = s.order_date
GROUP BY order_date, b.bronze_rows
ORDER BY order_date;

-- 2. What kinds of lines are there, and what are they worth?
SELECT line_type,
       count(*)                       AS lines,
       round(sum(line_amount_gbp), 2) AS amount_gbp
FROM silver.stg_orders
GROUP BY line_type
ORDER BY lines DESC;

-- 3. Lines that need a decision in Gold
SELECT count(*) FILTER (WHERE is_guest)         AS guest_lines,
       count(*) FILTER (WHERE NOT is_product)   AS non_product_lines,
       count(*) FILTER (WHERE is_repeated_line) AS repeated_lines
FROM silver.stg_orders;