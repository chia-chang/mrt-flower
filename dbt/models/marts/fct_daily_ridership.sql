-- Fact table (mart): one row per day of var('year'). This is what the flower reads.
-- It feeds every part of the flower, not just petal size:
--
-- daily_total       = sum of all OD trips that calendar day (00:00-23:59).
-- peak_hour         = the hour with the most trips that day.
-- peak_trips        = trips in that peak hour.
-- peak_concentration = peak_trips / daily_total, the share of the day in
--   one hour. Kept because it is easy to explain. NOTE: this is NOT the
--   flower's centre star. The star uses peak_ratio below.
-- peak_ratio        = peak_trips / mean hourly trips over operating hours
--   06:00-23:00. This IS the flower's centre star (its `pk`): how many
--   times busier the peak hour is than an average operating hour.
--   Jan 1: 129,268 / mean = 1.6011. p = 1 would mean a perfectly even day.
-- v_06_09 ... v_21_24 = the 6 petals, 3 hours each, service day 06:00 to
--   next-day 06:00 (see int_daily_petals). Their sum is petal_total.
-- petal_total       = sum of the 6 petals. Slightly different from
--   daily_total: the petals run on service days, so Jan 1's 00:00-05:59
--   belongs to the previous Dec 31, and next Jan 1 00:00-05:59 belongs to Dec 31.
--   Over the year the two totals differ by about 0.01%.
-- rainfall_mm, rainfall_max_hourly_mm = Taipei station, from the seed.
-- leaf_count        = 0, 1 or 2 leaves. 0 if rain < 0.5mm; 1 if >= 0.5mm;
--   2 if heavy rain: daily >= 80mm or one hour >= 40mm (CWA heavy-rain threshold).
-- is_holiday, holiday_name = from the holiday seed. Colour: wk = workday
--   (including make-up workday), we = weekend, nh = public holiday.
-- day_group, baseline_median, anomaly_pct = the stem tilt. Baseline is the
--   median petal_total of the same kind of day: a workday is compared with
--   the same weekday's workdays, a Saturday with Saturdays, a Sunday or
--   holiday with Sundays and holidays. anomaly_pct = petal_total / baseline - 1,
--   capped at +/-60% so a typhoon day does not bend the stem flat.
--   Quirk, same as the flower: in 2025, 2025-02-08 is the only make-up Saturday,
--   so its group has one member (itself) and its anomaly is 0.
with daily as (
    select
        trip_date as date,
        sum(hourly_trips) as daily_total,
        arg_max(hour, hourly_trips) as peak_hour,
        max(hourly_trips) as peak_trips,
        max(hourly_trips) * 1.0 / sum(hourly_trips) as peak_concentration,
        max(case when hour between 6 and 23 then hourly_trips end) * 1.0
            / avg(case when hour between 6 and 23 then hourly_trips end) as peak_ratio
    from {{ ref('int_hourly_ridership') }}
    where trip_date >= {{ year_start() }}
      and trip_date <= {{ year_end() }}
    group by trip_date
),
joined as (
    select
        d.date,
        d.daily_total,
        d.peak_hour,
        d.peak_trips,
        d.peak_concentration,
        d.peak_ratio,
        b.v_06_09,
        b.v_09_12,
        b.v_12_15,
        b.v_15_18,
        b.v_18_21,
        b.v_21_24,
        b.v_06_09 + b.v_09_12 + b.v_12_15 + b.v_15_18 + b.v_18_21 + b.v_21_24 as petal_total,
        r.rainfall_mm,
        r.rainfall_max_hourly_mm,
        case
            when r.rainfall_mm >= 80 or r.rainfall_max_hourly_mm >= 40 then 2
            when r.rainfall_mm >= 0.5 then 1
            else 0
        end as leaf_count,
        h.holiday_name,
        h.holiday_type,
        coalesce(h.holiday_type = 'holiday', false) as is_holiday,
        -- Flower colour: wk workday (incl. make-up workday), we weekend, nh holiday.
        case
            when coalesce(h.holiday_type = 'holiday', false) then 'nh'
            when coalesce(h.holiday_type = 'workday', false) then 'wk'
            when extract(dow from d.date) in (0, 6) then 'we'
            else 'wk'
        end as day_type,
        -- Baseline group, same rule as the flower:
        -- workday -> same weekday ("w" + 0=Sun..6=Sat), Saturday -> "sat",
        -- Sunday or holiday -> "sun".
        case
            when coalesce(h.holiday_type = 'workday', false) then 'w' || extract(dow from d.date)::varchar
            when coalesce(h.holiday_type = 'holiday', false) then 'sun'
            when extract(dow from d.date) = 6 then 'sat'
            when extract(dow from d.date) = 0 then 'sun'
            else 'w' || extract(dow from d.date)::varchar
        end as day_group
    from daily d
    left join {{ ref('int_daily_petals') }} b on b.date = d.date
    left join {{ ref('stg_reference__rainfall') }} r on r.date = d.date
    left join {{ ref('stg_reference__holidays') }} h on h.date = d.date
),
with_baseline as (
    select
        *,
        median(petal_total) over (partition by day_group) as baseline_median
    from joined
)
select
    date,
    daily_total,
    peak_hour,
    peak_trips,
    peak_concentration,
    peak_ratio,
    v_06_09,
    v_09_12,
    v_12_15,
    v_15_18,
    v_18_21,
    v_21_24,
    petal_total,
    rainfall_mm,
    rainfall_max_hourly_mm,
    leaf_count,
    holiday_name,
    holiday_type,
    is_holiday,
    day_type,
    day_group,
    baseline_median,
    greatest(-0.6, least(0.6, petal_total * 1.0 / baseline_median - 1)) as anomaly_pct
from with_baseline
order by date
