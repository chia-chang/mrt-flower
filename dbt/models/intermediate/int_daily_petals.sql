-- Intermediate: the flower's 6 petals, one row per service day of var('year').
-- A service day runs 06:00 to next-day 06:00, because the MRT's last
-- trains run past midnight. So hours 00:00-05:59 belong to the PREVIOUS
-- day's last bucket, not to their own calendar day.
--
-- Buckets (labels the flower shows): 06-09, 09-12, 12-15, 15-18, 18-21, 21-24.
-- Bucket 6 (21-24) = hours 21, 22, 23 that day + hours 0-5 the next day.
-- That is why staging keeps the next year's Jan 1 00:00-05:59: it is Dec 31's
-- last petal. Verified on January data: buckets 1-5 match the flower's
-- prototype exactly, and bucket 6 matches once the next day's 00:00-05:59
-- is added (e.g. 2025-01-01 bucket 6 = 152,201 + 11,256 = 163,457).
select
    service_date as date,
    sum(case when bucket = 1 then hourly_trips else 0 end) as v_06_09,
    sum(case when bucket = 2 then hourly_trips else 0 end) as v_09_12,
    sum(case when bucket = 3 then hourly_trips else 0 end) as v_12_15,
    sum(case when bucket = 4 then hourly_trips else 0 end) as v_15_18,
    sum(case when bucket = 5 then hourly_trips else 0 end) as v_18_21,
    sum(case when bucket = 6 then hourly_trips else 0 end) as v_21_24
from (
    select
        case when hour >= 6 then trip_date else trip_date - interval 1 day end as service_date,
        case
            when hour >= 6 and hour < 9 then 1
            when hour >= 9 and hour < 12 then 2
            when hour >= 12 and hour < 15 then 3
            when hour >= 15 and hour < 18 then 4
            when hour >= 18 and hour < 21 then 5
            else 6
        end as bucket,
        hourly_trips
    from {{ ref('int_hourly_ridership') }}
)
where service_date >= {{ year_start() }}
  and service_date <= {{ year_end() }}
group by service_date
