-- Staging: daily rainfall at Taipei station, one row per day.
-- Source is the seed seeds/rainfall_taipei_2025.csv (365 rows):
-- Central Weather Administration (CWA) CODiS, Taipei station daily data.
-- rainfall_mm = that day's total rainfall in mm.
-- rainfall_max_hourly_mm = the wettest single hour that day, in mm.
-- The flower's leaf uses both: 2 leaves means heavy rain (see mart).
select
    cast(date as date) as date,
    cast(rainfall_mm as double) as rainfall_mm,
    cast(rainfall_max_hourly_mm as double) as rainfall_max_hourly_mm
from {{ ref('rainfall_taipei_2025') }}
