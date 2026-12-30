{{ config(
    materialized='external',
    tags=['staging'],
    alias='stg_listings'
) }}

with raw as (
    select
        id, name, host_id, host_name, neighbourhood_group, neighbourhood,
        latitude, longitude, room_type, price, minimum_nights,
        number_of_reviews, last_review, reviews_per_month,
        calculated_host_listings_count, availability_365,
        number_of_reviews_ltm, license, ingested_on
    from {{ source('raw', 'listings') }}
),
dup_ids as (
    select id from raw group by id having count(*) > 1
),
p95 as (
    select percentile_cont(0.95) within group (order by price) as price_p95
    from raw where price is not null
),
flagged as (
    select
        r.*,
        (r.id is null or r.id in (select id from dup_ids)) as bad_id,
        (r.price is null) as missing_price,
        coalesce(r.price <= 0, false) as non_positive_price,
        coalesce(r.latitude not between 35.4 and 35.9
                 or r.longitude not between 139.4 and 140.0, false) as bad_coords,
        coalesce(r.room_type not in ('Entire home/apt', 'Private room',
                                     'Shared room', 'Hotel room'), false) as unknown_room_type,
        coalesce(r.price > (select price_p95 from p95), false) as price_outlier
    from raw r
)
select
    id, name, host_id, host_name, neighbourhood_group, neighbourhood,
    latitude, longitude, room_type, price, minimum_nights,
    number_of_reviews, last_review, reviews_per_month,
    calculated_host_listings_count, availability_365,
    number_of_reviews_ltm, license, ingested_on,
    price_outlier
from flagged
where not (bad_id or missing_price or non_positive_price or bad_coords or unknown_room_type)
