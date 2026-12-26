-- A test passes when it returns no rows.
-- Every day with orders needs exactly one rate for each of the 3 currencies.

SELECT
    o.order_date,
    COUNT(r.quote_currency)          AS rates_found,
    COUNT(distinct r.quote_currency) AS currencies_found
FROM (SELECT DISTINCT order_date FROM {{ ref('stg_orders') }}) AS o
LEFT JOIN {{ ref('stg_exchange_rates') }} AS r
    ON r.rate_date = o.order_date
GROUP BY o.order_date
HAVING COUNT(r.quote_currency) <> 3
    OR COUNT(DISTINCT r.quote_currency) <> 3
