-- Petals use the service day (06:00 to next 06:00); daily_total uses the calendar day
-- (00:00-23:59). The early-morning hours land on different days, so the two differ a little.
-- In 2025 the gap is between -2% and +6.5%. Over 10% means part of the data is missing
-- (e.g. a monthly file was not read), so check the inputs.
select date, daily_total, petal_total,
       petal_total * 1.0 / daily_total - 1 as diff_pct
from {{ ref('fct_daily_ridership') }}
where abs(petal_total * 1.0 / daily_total - 1) > 0.10
