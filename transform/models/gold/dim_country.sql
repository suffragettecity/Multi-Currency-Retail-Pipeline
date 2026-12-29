-- One row per country. country_key is the name as it came from the shop.

select distinct
    country             as country_key,
    case country
        when 'EIRE'         then 'Ireland'
        when 'RSA'          then 'South Africa'
        when 'USA'          then 'United States'
        when 'Korea'        then 'South Korea'
        when 'Unspecified'  then 'Unknown'
        else country
    end                         as country_name,
    country = 'United Kingdom'  as is_domestic
from {{ ref('stg_orders') }}