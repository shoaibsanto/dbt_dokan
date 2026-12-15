select
    o.order_id,
    o.order_date,
    o.status,
    o.payment_method,
    o.amount_taka,
    c.customer_id,
    c.customer_name,
    c.district
from {{ ref('stg_orders') }} as o
left join {{ ref('stg_customers') }} as c
    on o.customer_id = c.customer_id