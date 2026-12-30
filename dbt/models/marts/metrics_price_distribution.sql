{{ config(
    materialized='external',
    tags=['mart'],
    alias='metrics_price_distribution'
) }}

select
    id,
    price,
    minimum_nights,
    quality_flag_price_outlier
from {{ ref('listings') }}