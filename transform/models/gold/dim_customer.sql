-- one row per customer. All orders without a customer ID share one GUEST row.
-- Country is not here because a customer can order from more than one country.

select
    coalesce(customer_id, 'GUEST')    as customer_key,
    customer_id is null               as is_guest,
    min(order_date)                   as first_seen_date,
    max(order_date)                   as last_seen_date
from {{ ref('stg_orders') }}
group by customer_id