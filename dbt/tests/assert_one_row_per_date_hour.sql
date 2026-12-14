-- int_hourly_ridership has a grain of one row per date and hour.
-- Two rows for the same date and hour means the aggregation is wrong,
-- and the petals downstream would be double counted.
select trip_date, hour, count(*) as n
from {{ ref('int_hourly_ridership') }}
group by trip_date, hour
having count(*) > 1
