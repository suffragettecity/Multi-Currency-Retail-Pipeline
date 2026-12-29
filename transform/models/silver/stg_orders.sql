-- one row per day and currency, unpacked from the raw json.

WITH typed AS (
    SELECT 
        TRIM(invoice)                                   AS invoice,
        UPPER(stock_code)                                  AS stock_code,
        NULLIF(TRIM(description), '')                   AS description,
        quantity::numeric::integer                      AS quantity,
        invoice_date::timestamp                         AS invoiced_at,
        price::numeric                                  AS unit_price_gbp,
        regexp_replace(trim(customer_id), '\.0$', '')   AS customer_id,
        TRIM(country)                                   AS country,
        source_sheet,
        batch_date,
        ingested_at
    FROM {{ source('bronze', 'orders_raw') }}
        
),  

-- The Excel file has two sheets, and early December 2010 is in both.
-- First, number identical lines inside each sheet: 1, 2, 3...
numbered AS (

    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY source_sheet, invoice, stock_code, description, quantity,
                         invoiced_at, unit_price_gbp, customer_id, country
            ORDER BY ingested_at
        ) AS line_copy
    FROM typed

),

-- Then keep each numbered line once across the sheets. This removes the
-- overlap, but keeps a line that one sheet really lists twice.
deduplicated AS (

    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY invoice, stock_code, description, quantity,
                         invoiced_at, unit_price_gbp, customer_id, country, line_copy
            ORDER BY source_sheet
        ) AS sheet_copy
    FROM numbered

)

SELECT
    md5(concat_ws('|', invoice, stock_code, coalesce(description, '-'), quantity,
                  invoiced_at, unit_price_gbp, coalesce(customer_id, '-'),
                  coalesce(country, '-'), line_copy))          as order_line_id,
    invoice,
    stock_code,
    description,
    quantity,
    unit_price_gbp,
    quantity * unit_price_gbp                                  as line_amount_gbp,
    invoiced_at,
    invoiced_at::date                                          as order_date,
    customer_id,
    country,
    CASE
        when invoice ilike 'C%'                       then 'cancellation'
        when invoice ilike 'A%'                       then 'adjustment'
        when unit_price_gbp = 0                       then 'zero_price'
        when quantity > 0 and unit_price_gbp > 0      then 'sale'
        else 'unknown'
    END                                                        as line_type,
    customer_id is null                                        as is_guest,
    -- Product codes start with 5 digits or DCGS. Others are postage, fees and so on.
    stock_code ~ '^([0-9]{5}|DCGS)'                            as is_product,
    line_copy > 1                                              as is_repeated_line,
    batch_date,
    ingested_at
FROM deduplicated
WHERE sheet_copy = 1