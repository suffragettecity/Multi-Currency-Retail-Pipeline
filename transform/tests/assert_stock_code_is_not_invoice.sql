-- A product code should never be the same as the invoice number.
select order_line_id, invoice, stock_code
from {{ ref('stg_orders') }}
where upper(invoice) = stock_code
