-- 1. What is loaded for each day?
SELECT batch_date, count(*) AS order_rows, max(ingested_at) AS ingested_at
FROM bronze.orders_raw
GROUP BY batch_date
ORDER BY batch_date;

-- 2. Exchange rates, unpacked from the raw JSON
SELECT r.batch_date, x.quote, x.rate
FROM bronze.exchange_rates_raw AS r
CROSS JOIN LATERAL jsonb_to_recordset(r.payload) AS x(quote text, rate numeric)
ORDER BY r.batch_date, x.quote;

-- 3. This will be cleaned by silver
SELECT count(*) FILTER (WHERE invoice ILIKE 'C%')   AS cancelled_rows,
       count(*) FILTER (WHERE customer_id IS NULL)  AS missing_customer,
       count(*) FILTER (WHERE description IS NULL)  AS missing_description
FROM bronze.orders_raw;

-- 4. Sales in pounds and dirhams
SELECT o.batch_date,
       round(sum(o.quantity::numeric * o.price::numeric), 2)          AS revenue_gbp,
       round(sum(o.quantity::numeric * o.price::numeric) * x.rate, 2) AS revenue_aed
FROM bronze.orders_raw AS o
JOIN bronze.exchange_rates_raw AS r USING (batch_date)
CROSS JOIN LATERAL jsonb_to_recordset(r.payload) AS x(quote text, rate numeric)
WHERE x.quote = 'AED'
GROUP BY o.batch_date, x.rate
ORDER BY o.batch_date;