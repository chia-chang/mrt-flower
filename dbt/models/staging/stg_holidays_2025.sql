-- Staging: Taiwan public holidays and make-up workdays in 2025, one row per day.
-- Source is the seed seeds/holidays_2025.csv (35 rows).
-- Only days that are a holiday (or a make-up workday) are listed.
-- A normal weekday or weekend has no row here, so the mart left-joins it.
-- holiday_type is 'holiday' (放假) or 'workday' (補班, e.g. Sat 2025-02-08).
select
    cast(date as date) as date,
    holiday_name,
    holiday_type
from {{ ref('holidays_2025') }}
