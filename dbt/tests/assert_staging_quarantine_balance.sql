-- Баланс: raw = staging + quarantine
with raw_count as (
    select count(*) as c from {{ source('raw', 'listings') }}
),
stg_count as (
    select count(*) as c from {{ ref('stg_listings') }}
),
quarantine_count as (
    select count(*) as c from {{ ref('quarantine_listings') }}
)
select *
from raw_count, stg_count, quarantine_count
where raw_count.c <> stg_count.c + quarantine_count.c