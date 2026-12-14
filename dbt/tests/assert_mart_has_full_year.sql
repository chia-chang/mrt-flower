-- The mart has one row per day, so its row count must equal the days in the year:
-- 365, or 366 in a leap year. Computed as (next Jan 1 - this Jan 1), not hard-coded.
-- Catches an extra row (e.g. the December file's next-year Jan 1 leaking in)
-- and missing rows (e.g. a monthly file that was not downloaded).
-- dbt rule: a test fails if its query returns any rows.
select count(*) as days
from {{ ref('fct_daily_ridership') }}
having count(*) != ({{ next_year_start() }} - {{ year_start() }})
