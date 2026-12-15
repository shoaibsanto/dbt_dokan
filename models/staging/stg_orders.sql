with source as (

    select * from {{ source('dokan_raw', 'raw_orders') }}

),

numbered as (

    select
        *,
        row_number() over (
            partition by order_id
            order by _loaded_at desc
        ) as row_num
    from source

)

select
    cast(order_id as integer) as order_id,
    cast(customer_id as integer) as customer_id,
    cast(order_date as date) as order_date,
    lower(trim(status)) as status,
    payment_method,
    cast(amount_taka as integer) as amount_taka
from numbered
where row_num = 1