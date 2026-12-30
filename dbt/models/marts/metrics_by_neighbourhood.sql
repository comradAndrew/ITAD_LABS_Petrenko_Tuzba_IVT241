{{ config(
    materialized='external',
    tags=['mart'],
    alias='metrics_by_neighbourhood'
) }}

select
    neighbourhood,
    count(*) as listings_count,
    round(avg(price), 2) as avg_price,
    round(avg(quality_flag_price_outlier::int), 4) as price_outlier_share,
    round(count(*) * 100.0 / nullif(sum(count(*)) over (), 0), 2) as listings_share_pct
from {{ ref('listings') }}
group by neighbourhood