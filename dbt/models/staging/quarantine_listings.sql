{{ config(
    materialized='external',
    tags=['staging'],
    alias='quarantine_listings'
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
flagged as (
    select
        r.*,
        (r.id is null or r.id in (select id from dup_ids)) as bad_id,
        (r.price is null) as missing_price,
        coalesce(r.price <= 0, false) as non_positive_price,
        coalesce(r.latitude not between 35.4 and 35.9
                 or r.longitude not between 139.4 and 140.0, false) as bad_coords,
        coalesce(r.room_type not in ('Entire home/apt', 'Private room',
                                     'Shared room', 'Hotel room'), false) as unknown_room_type
    from raw r
)

select
    id,
    neighbourhood,
    room_type,
    price,
    minimum_nights,
    latitude,
    longitude,
    concat_ws('; ',
        case when bad_id then 'unique_listing_id' end,
        case when missing_price then 'non_null_price' end,
        case when non_positive_price then 'positive_price' end,
        case when bad_coords then 'valid_lat_lon' end,
        case when unknown_room_type then 'known_room_type' end
    ) as quality_rule_ids,
    concat_ws('; ',
        case when bad_id then 'Повторяющийся или пустой id' end,
        case when missing_price then 'Пропущена цена' end,
        case when non_positive_price then 'Цена <= 0' end,
        case when bad_coords then 'Координаты вне Токио' end,
        case when unknown_room_type then 'Неизвестный тип жилья' end
    ) as quarantine_reason
from flagged
where bad_id or missing_price or non_positive_price or bad_coords or unknown_room_type
