-- Staging: daily rainfall at Taipei station for var('year'), one row per day.
-- Source is the seed seeds/rainfall_taipei.csv, written by src/download_rainfall.py:
-- Central Weather Administration (CWA) CODiS, Taipei station (466920) daily data.
-- rainfall_mm = that day's total rainfall in mm.
-- rainfall_max_hourly_mm = the wettest single hour that day, in mm.
-- The flower's leaf uses both: 2 leaves means heavy rain (see mart).
select
    cast(date as date) as date,
    cast(rainfall_mm as double) as rainfall_mm,
    cast(rainfall_max_hourly_mm as double) as rainfall_max_hourly_mm
from {{ ref('rainfall_taipei') }}
where cast(date as date) between {{ year_start() }} and {{ year_end() }}
