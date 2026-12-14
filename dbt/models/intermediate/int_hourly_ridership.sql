-- Intermediate: total trips per date and hour, summed over all stations.
-- This is where the flower's peak hour comes from.
select
    trip_date,
    hour,
    sum(trips) as hourly_trips
from {{ ref('stg_metro__od_hourly') }}
group by trip_date, hour
