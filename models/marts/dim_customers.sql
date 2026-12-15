with orders as (

    select
        customer_id,
        min(order_date)   as first_order_date,
        count(*)          as total_orders,
        sum(amount_taka)  as total_spent_taka
    from {{ ref('stg_orders') }}
    where status = 'delivered'
    group by customer_id

)

select
    c.customer_id,
    c.customer_name,
    c.district,
    d.division,
    d.delivery_days,
    c.joined_on,
    o.first_order_date,
    coalesce(o.total_orders, 0)      as total_orders,
    coalesce(o.total_spent_taka, 0)  as total_spent_taka
from {{ ref('stg_customers') }} as c
left join {{ ref('district_divisions') }} as d
    on c.district = d.district
left join orders as o
    on c.customer_id = o.customer_id