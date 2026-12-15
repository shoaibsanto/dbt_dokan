select
    payment_method,
    count(*) as orders,
    sum(amount_taka) as taka,
    round(100.0 * sum(amount_taka) / sum(sum(amount_taka)) over (), 1) as share_pct
from {{ ref('fct_orders') }}
where status = 'delivered'
group by payment_method
order by taka desc