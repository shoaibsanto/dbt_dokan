select
    order_id,
    status,
    amount_taka
from {{ ref('stg_orders') }}
where status = 'delivered'
  and (amount_taka is null or amount_taka <= 0)