-- Staging: clean one year of hourly OD files, nothing else.
-- Source: metro.od_hourly, defined in models/staging/metro/_metro__sources.yml
-- (the 12 monthly files of var('year') in data/raw/, not in git).
-- Source column names are in Chinese (date, hour, entry, exit, trips) and renamed here.
-- One row = one entry station -> one exit station, in one hour.
-- Most rows are 0. That is normal: most OD pairs have no trips in a given hour.
--
-- Date filter: keep Jan 1 to Dec 31 of the year, plus Jan 1 00:00-05:59 of
-- the next year. Why? The MRT runs all night on New Year's Eve, so Dec 31's
-- last petal (21:00-24:00) needs the next morning's 00:00-05:59.
-- Those early-morning trips belong to Dec 31's service day.
-- The December file carries those next-year rows, and the mart only keeps
-- dates of the year, so the mart still has exactly one row per day.
select
    cast("日期" as date) as trip_date,
    cast("時段" as integer) as hour,
    "進站" as entry_station,
    "出站" as exit_station,
    cast("人次" as integer) as trips
from {{ source('metro', 'od_hourly') }}
where cast("日期" as date) >= {{ year_start() }}
  and (
    cast("日期" as date) <= {{ year_end() }}
    or (cast("日期" as date) = {{ next_year_start() }} and cast("時段" as integer) <= 5)
  )
