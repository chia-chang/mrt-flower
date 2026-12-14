-- Centre star peak_ratio = busiest hour / average hourly trips over 06:00-23:00.
-- A maximum can never be below the average, so peak_ratio must be >= 1.
-- Below 1 means the formula or the hour range is wrong. 2025 range: about 1.53 to 2.42.
select date, peak_ratio
from {{ ref('fct_daily_ridership') }}
where peak_ratio < 1
