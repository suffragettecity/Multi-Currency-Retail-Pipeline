CREATE SCHEMA IF NOT EXISTS bronze;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;

CREATE TABLE IF NOT EXISTS bronze.orders_raw (
    invoice       text,
    stock_code    text,
    description   text,
    quantity      text,
    invoice_date  text,
    price         text,
    customer_id   text,
    country       text,
    source_sheet  text,
    source        text        NOT NULL,
    batch_date    date        NOT NULL,
    ingested_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS orders_raw_batch_date_idx
    ON bronze.orders_raw (batch_date);

-- One row per day - the API's whole JSON answer
CREATE TABLE IF NOT EXISTS bronze.exchange_rates_raw (
    payload      jsonb       NOT NULL,
    source       text        NOT NULL,
    batch_date   date        PRIMARY KEY,
    ingested_at  timestamptz NOT NULL DEFAULT now()
);