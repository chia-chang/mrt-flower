-- Staging: clean the 2025 hourly OD files, nothing else.
-- Source: mrt_raw.od_hourly, defined in models/staging/sources.yml
-- (12 monthly files in data/raw/, not in git).
-- Source columns are Chinese: 日期, 時段, 進站, 出站, 人次
-- One row = one entry station -> one exit station, in one hour.
-- Most rows are 0. That is normal: most OD pairs have no trips in a given hour.
--
-- Date filter: keep 2025-01-01 to 2025-12-31, plus 2026-01-01 00:00-05:59 only.
-- Why keep one morning of 2026? The MRT runs all night on New Year's Eve,
-- so 2025-12-31's last petal (21:00-24:00) needs 2026-01-01 00:00-05:59.
-- Those early-morning trips belong to 2025-12-31's service day, not to 2026.
-- The Dec file also carries a 2026-01-01 row totalling 112,999 trips; only
-- its 00:00-05:59 hours are kept here, the rest is dropped, and the mart
-- only keeps 2025 dates, so the mart is still exactly 365 rows.
-- The first simple fix (keep 2025 only) was right for getting 365 rows;
-- this is the refinement that keeps 2025-12-31's last petal complete.
select
    cast("日期" as date) as trip_date,
    cast("時段" as integer) as hour,
    "進站" as entry_station,
    "出站" as exit_station,
    cast("人次" as integer) as trips
from {{ source('mrt_raw', 'od_hourly') }}
where cast("日期" as date) >= date '2025-01-01'
  and (
    cast("日期" as date) <= date '2025-12-31'
    or (cast("日期" as date) = date '2026-01-01' and cast("時段" as integer) <= 5)
  )
