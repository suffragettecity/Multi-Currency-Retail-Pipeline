-- One row per order line, with the amount in all four currencies.

WITH rates AS (
    -- turn 3 rows per day into one row per day, so the join below
    -- can never multiply the order lines.
    SELECT 
        rate_date, 
        MAX(rate) FILTER (WHERE quote_currency = 'USD') AS usd,
        MAX(rate) FILTER (WHERE quote_currency = 'EUR') AS eur,
        MAX(rate) FILTER (WHERE quote_currency = 'AED') AS aed,
    from {{ ref('stg_exchange_rates') }}
    group by rate_date

)

SELECT
    o.order_line_id,
    o.invoice,

    -- Keys that link to the dim_* tables
    o.order_date                        AS date_key,
    o.stock_code                        AS product_key,
    COALESCE(o.customer_id, 'GUEST')    AS customer_key,
    o.country                           AS country_key,

    -- Revenue Rule. It lives only here. Reports use revenue_type.
    CASE 
        WHEN o.line_type = 'zero_price'                        THEN 'zero_price'
        WHEN o.line_type = 'sale' and o.is_product             THEN 'product_sale'
        WHEN o.line_type = 'cancellation' and o.is_product     THEN 'product_return'
        else 'non_product'
    end                             AS revenue_type,

    o.quantity,
    o.unit_price_gbp,
    o.line_amount_gbp                   AS amount_gbp,
    o.line_amount_gbp * r.usd           AS amount_usd,
    o.line_amount_gbp * r.eur           AS amount_eur,
    o.line_amount_gbp * r.aed           AS amount_aed

FROM {{ ref('stg_orders') }} AS o

-- LEFT JOIN - a missing rate leaves an empty amount, which a test catches.
-- An inner join would silently drop the sales instead.
LEFT JOIN rates AS r
    ON r.rate_date = o.order_date

