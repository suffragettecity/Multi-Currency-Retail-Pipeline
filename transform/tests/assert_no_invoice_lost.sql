-- ensures every invoice in bronze must still exist in silver.

SELECT DISTINCT b.invoice
FROM {{ source('bronze', 'orders_raw') }} AS b
LEFT JOIN {{ ref ('stg_orders') }} AS s
    ON s.invoice = TRIM(b.invoice)
WHERE s.invoice IS NULL