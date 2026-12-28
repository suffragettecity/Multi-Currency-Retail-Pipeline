-- One row per day and currency. 1 GBP = rate_from_gbp units of the currency.

select rate_date as date_key, quote_currency as currency_key, rate as rate_from_gbp
from {{ ref('stg_exchange_rates') }}

union all

-- Pounds to pounds is always 1, so reports can treat GBP like the others.
select distinct rate_date, 'GBP', 1::numeric
from {{ ref('stg_exchange_rates') }}
