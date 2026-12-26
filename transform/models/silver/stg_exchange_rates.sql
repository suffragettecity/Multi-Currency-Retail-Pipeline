SELECT 
    r.date              AS rate_date,
    r.base              AS base_currency,
    r.quote             AS quote_currency,
    r.rate              AS rate,
    raw.batch_date,
    raw.ingested_at
FROM {{ source('bronze', 'exchange_rates_raw') }} AS RAW
CROSS JOIN LATERAL jsonb_to_recordset(raw.payload)
    AS r (date DATE, base TEXT, quote TEXT, rate NUMERIC)

