{{ config(
    materialized='external',
    tags=['mart'],
    alias='metrics_by_neighbourhood_roomtype'
) }}

select
    neighbourhood,
    room_type,
    count(*) as listings_count,
    round(avg(price), 2) as avg_price,
    round(avg(quality_flag_price_outlier::int), 4) as price_outlier_share
from {{ ref('listings') }}
group by neighbourhood, room_type