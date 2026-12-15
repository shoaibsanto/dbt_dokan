{% set payment_methods = ['bkash', 'nagad', 'cod', 'card'] %}

select
    order_date,
    count(*)          as total_orders,
    sum(amount_taka)  as total_taka,
    {% for method in payment_methods %}
    sum(case when payment_method = '{{ method }}' then amount_taka else 0 end) as {{ method }}_taka{% if not loop.last %},{% endif %}
    {% endfor %}
from {{ ref('fct_orders') }}
where status = 'delivered'
group by order_date
order by order_date