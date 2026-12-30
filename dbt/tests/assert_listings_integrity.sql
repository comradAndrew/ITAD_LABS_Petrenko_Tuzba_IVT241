-- В витрине не должно быть критических нарушений
select *
from {{ ref('listings') }}
where price is null
   or price <= 0
   or not coalesce(latitude between 35.4 and 35.9, false)
   or not coalesce(longitude between 139.4 and 140.0, false)
   or not coalesce(room_type in ('Entire home/apt', 'Private room', 'Shared room', 'Hotel room'), false)