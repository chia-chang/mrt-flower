-- Staging: Taiwan public holidays and make-up workdays of var('year'), one row per day.
-- Source is the seed seeds/holidays.csv, which holds every year the project has built.
-- Only days that are a holiday (or a make-up workday) are listed.
-- A normal weekday or weekend has no row here, so the mart left-joins it.
-- holiday_type is 'holiday' (day off) or 'workday' (make-up workday, e.g. Sat 2025-02-08).
select
    cast(date as date) as date,
    holiday_name,
    holiday_type
from {{ ref('holidays') }}
where cast(date as date) between {{ year_start() }} and {{ year_end() }}
