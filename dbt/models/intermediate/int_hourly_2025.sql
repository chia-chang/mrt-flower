-- Intermediate: total trips per date and hour.
-- This is where the flower's peak hour comes from.
select
    trip_date,
    hour,
    sum(trips) as hourly_trips
from {{ ref('stg_mrt_od_2025') }}
group by trip_date, hour
