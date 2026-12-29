select currency_key, currency_name
from (values
    ('GBP', 'British pound'),
    ('USD', 'US dollar'),
    ('EUR', 'Euro'),
    ('AED', 'UAE dirham')
) as c (currency_key, currency_name)