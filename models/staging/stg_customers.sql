select
    cast(customer_id as integer) as customer_id,
    trim(full_name) as customer_name,
    district,
    cast(joined_on as date) as joined_on
from {{ source('dokan_raw', 'raw_customers') }}