# mrt-flower — dbt pipeline, full year 2025 (complete version)

Raw 12 monthly OD files → dbt → one 365-row table → the flower reads it.
This is the complete version: the mart now feeds **every** part of the
flower, not just petal size and the centre star.

## What the mart feeds

| Flower part | Mart columns | How it is calculated |
|---|---|---|
| Petal size (6 petals) | `v_06_09` … `v_21_24` | 3-hour buckets, service day 06:00 to next-day 06:00 |
| Centre star | `peak_ratio` (`pk`) | Peak-hour trips / mean hourly trips, 06:00–23:00 |
| Stem tilt | `anomaly_pct` | Today vs median of the same kind of day, capped ±60% |
| Leaf | `leaf_count` (0, 1, 2) | Taipei daily rainfall: <0.5mm none, ≥0.5mm one, heavy rain two |
| Colour | `day_type` | `wk` workday, `we` weekend, `nh` public holiday |

`daily_total`, `peak_hour`, `peak_trips` and `peak_concentration`
(peak share of the day) are in the mart too.

## Two corrections in this version

Read these first, because they change what the earlier version said.

**1. The centre star is `peak_ratio`, not `peak_concentration`.**
The earlier version said the star was `peak_concentration`
(peak trips / daily total, e.g. Jan 1 is 0.088). That is wrong.
The flower's star is `p = peak trips / mean hourly trips over 06:00–23:00`.
Jan 1: 129,268 / mean = **1.6011**. A value of 1 would mean a perfectly
even day; higher means the crowd is squeezed into one hour.
`peak_concentration` stays in the mart because it is easy to explain,
but it is not the star. This was checked against the flower's own
numbers: `peak_ratio` matches the prototype's `pk` exactly, Jan 1–31.

**2. The 366-day fix, refined.**
The simple fix was: staging keeps 2025 only, so the mart is 365 rows.
That is still right for the row count. This version refines it by one
morning: staging also keeps **2026-01-01 00:00–05:59**, because the MRT
runs all night on New Year's Eve and those trips belong to
2025-12-31's last petal (21:00–24:00). The rest of 2026-01-01 is
dropped, and the mart only keeps 2025 dates, so it is still 365 rows.
The Dec file's extra 2026-01-01 row (112,999 trips) is what made the
mart 366 rows before; only its 00:00–05:59 hours survive now.

## The Jan check, already done

The Jan-only project already proved the SQL is right. That was a
one-time check, not part of this project:

- Raw Jan total: **60,012,939 trips**
- 365.html Jan total: **60,017,018 trips**
- Difference: **-4,079 trips, -0.007%** for the month
- Daily difference: max **0.41%** (Jan 9)
- Peak hour and peak trips: **31 / 31 days match exactly**

Why the small gap? The petals run on service days (06:00 to next-day
06:00), while `daily_total` runs on calendar days (00:00–23:59).
Jan 1's 00:00–05:59 (10,100 trips) belongs to 2024-12-31's service day,
so the petal sum for January (60,017,018) is exactly the raw calendar
total plus the overnight tails. The remaining -4,079 is a limitation to
note in the methods, not a blocker: the OD file was likely revised
after 365.html was built, or the HTML used a slightly different cut.
Do not hide it.

This complete version was also tested with the January file only:
`dbt seed` PASS 2/2, `dbt run` PASS 6/6, `dbt test` PASS 43/43.
Petals Jan 1–30 match the prototype exactly; Jan 31's last petal is
short by 14,179 in that test because the Feb 1 00:00–05:59 tail was
not in the January file. With all 12 files it will match.

## Telemetry — sinter-collect.com

dbt by default sends anonymous usage stats to
`fishtownanalytics.sinter-collect.com`. It is not needed. This project
turns it off in `profiles.yml`:

```yaml
config:
  send_anonymous_usage_stats: False
```

dbt works exactly the same without it.

## Files

- `dbt_project.yml` — project name and folders
- `profiles.yml` — DuckDB, local file `mrt_2025.duckdb`. No server, no cloud, no cost. Telemetry off (see above).
- `models/staging/stg_mrt_od_2025.sql` — clean Chinese columns to English, all 12 months, plus the 2026-01-01 00:00–05:59 tail
- `models/staging/stg_rainfall_2025.sql` — daily rainfall from the seed
- `models/staging/stg_holidays_2025.sql` — holidays and make-up workdays from the seed
- `models/staging/schema.yml` — column descriptions + tests
- `models/intermediate/int_hourly_2025.sql` — trips per date + hour
- `models/intermediate/int_buckets_2025.sql` — the 6 petal buckets per service day
- `models/intermediate/schema.yml` — descriptions + tests
- `models/marts/mart_daily_2025.sql` — one row per day: everything the flower needs
- `models/marts/schema.yml` — mart descriptions + tests
- `seeds/rainfall_taipei_2025.csv` — 365 rows, Taipei station daily rain (CWA CODiS)
- `seeds/holidays_2025.csv` — 35 rows, 2025 Taiwan holidays + one make-up workday
- `seeds/schema.yml` — seed descriptions + tests
- `scripts/export_mart.py` — exports the mart to `data/processed/mart_daily_2025.json` for the flower HTML to read

Raw data is NOT in this folder. It is about 3.6 GB for 12 months
and gitignored. Copy it in Step 2 below.

## Step 1 — Python (do this once)

Do NOT use Anaconda Python 3.8. It failed to install DuckDB before
(it tries to compile from source). Use Python 3.12.

This folder is separate from `mrt-dbt-2025` (the 366-day fix stays
there as a checkpoint). Open this folder in VS Code, open the
Terminal, and run one command at a time:

```bash
python3.12 -m venv .venv
```

```bash
source .venv/bin/activate
```

```bash
pip install dbt-duckdb
```

```bash
dbt --version
```

You should see dbt Core 1.12.8 and duckdb plugin 1.11.1.
Leave the venv activated for the rest of this session.

## Step 2 — Copy the 12 monthly raw files (do this once)

Source: Taipei MRT, "台北捷運每日分時各站OD流量統計資料",
one file per month of 2025. You already have them in
`mrt-dbt-jan/data/raw/`, so copy from there, one command:

```bash
cp ../mrt-dbt-jan/data/raw/mrt_od_2025_*.csv data/raw/
```

The staging model reads `data/raw/mrt_od_2025_*.csv`, so any file
with a different name will be missed. Check with:

```bash
ls -1 data/raw/
```

You should see 12 files, `mrt_od_2025_01.csv` to
`mrt_od_2025_12.csv`. No 2026 file: the Dec file already carries the
2026-01-01 overnight tail inside it, staging picks out just the
00:00–05:59 part.

## Step 3 — Run dbt

In the Terminal, in the `mrt-dbt-2025-complete` folder, with the venv
activated, run one command at a time:

```bash
dbt debug --profiles-dir .
```

```bash
dbt seed --profiles-dir .
```

```bash
dbt run --profiles-dir .
```

```bash
dbt test --profiles-dir .
```

What each one does:

- `dbt debug` — checks the connection. Look for "All checks passed!"
- `dbt seed` — loads the 2 seeds: rainfall 365 rows, holidays 35 rows. Look for `PASS=2`.
- `dbt run` — builds 3 staging + 2 intermediate + 1 mart = 6 models. Look for `PASS=6`.
- `dbt test` — runs the tests in the `schema.yml` files. Look for `PASS=43`.

`dbt run` takes a while on 12 months. Jan took about 18 seconds;
12 months is about 12 times the raw data, so expect several minutes.
`dbt test` on 12 months took several minutes on the January run too.
Let both finish; do not interrupt them.

## Step 4 — Check the numbers

`dbt show` only prints 5 rows by default. First look at the first 5:

```bash
dbt show --profiles-dir . --select mart_daily_2025 --limit 5
```

Sanity checks — these are the Jan values, already verified:

- Jan 1: daily_total 1,463,384, peak hour 17, peak trips 129,268, peak_ratio 1.6011, petals [109114, 223145, 314625, 367307, 286892, 163457], rain 8.0mm, 1 leaf, 元旦
- Jan 28: daily_total 793,720, peak hour 16, peak trips 71,073. That is the
  lowest day, Lunar New Year Eve.
- Jan total: 60,012,939

Then count the year. The `duckdb` command-line tool is not installed,
so use Python (same as before), one command:

```bash
python -c "import duckdb; con=duckdb.connect('mrt_2025.duckdb', read_only=True); print(con.execute('select count(*) as days, sum(daily_total) as annual_total, sum(petal_total) as petal_total from mart_daily_2025').fetchall())"
```

You should see:

- `days` = **365** (not 366 — the 2026-01-01 row is gone)
- `annual_total` = **766,535,489** (the 766,648,488 from the 366-row run, minus the 112,999 extra day)
- `petal_total` = close to **766,649,665** (the 365.html year total), within about 0.1%

Write down the numbers you actually get. If `days` is not 365,
stop and check `data/raw/` first.

## Step 5 — Export the mart for the flower

One command, with the venv activated:

```bash
python scripts/export_mart.py
```

It writes `data/processed/mart_daily_2025.json` — 365 days in the
flower's own shape (`d`, `v` petals, `h` holiday, `r`/`rh` rain,
`pk` peak ratio, `ph` peak hour, `pv` peak trips). That file is small
and IS meant to go on GitHub, so the flower HTML can read it instead
of having the numbers baked in. The raw 3.6 GB stays out.

The HTML change itself (make 365.html fetch this JSON) is the next
step after this runs. It is one small change, not a rebuild.

## Methods and limitations (for the portfolio page)

- **Source:** Taipei MRT hourly OD files, 12 months, ~150M rows.
  Rainfall: CWA CODiS, Taipei station daily data. Holidays: 2025
  Taiwan official holiday calendar (Lunar New Year Jan 25–Feb 2,
  Peace Memorial Day Feb 28–Mar 2, Children's Day / Tomb Sweeping
  Apr 3–6, Dragon Boat May 30–Jun 1, Mid-Autumn Oct 4–6,
  National Day Oct 10–12, plus Teachers' Day, Retrocession Day,
  Constitution Day). The rainfall and holiday seeds were transcribed
  from the values pulled for the flower prototype; re-pull from CODiS
  and the official calendar to verify before publishing.
- **Service day:** petals run 06:00 to next-day 06:00; 00:00–05:59
  counts toward the previous day's last petal. `daily_total` runs on
  calendar days. The two yearly totals differ by about 0.01%.
- **Baseline:** median of the same kind of day (same weekday for
  workdays, Saturdays together, Sundays and holidays together).
  dbt's `median()` averages the two middle values when a group has
  an even count; the flower's JavaScript took the upper middle one.
  The difference is tiny, but it is a real difference — say so.
- **Feb 8 quirk:** 2025-02-08 is the only make-up Saturday, so its
  baseline group has one member (itself) and its anomaly is 0.
- **Rainfall gaps:** 6 dry December days (Dec 17, 18, 19, 24, 29, 30)
  had no hourly rainfall value and daily rain 0.0, so their hourly
  value is filled as 0.0. Leaf count is 0 either way.
- **Jan validation:** raw Jan total 60,012,939 vs 365.html 60,017,018
  (-0.007%, max daily 0.41%). Peak hour and peak trips match 31/31 days.
- **What dbt does not do:** the HTML/CSS/JS flower drawing, colours,
  petal shapes and layout. dbt outputs numbers; the flower draws them.

## GitHub layout (when this is ready to publish)

Only one dbt project goes up, not two. `mrt-dbt-jan` stays local.
This folder becomes `dbt/` in the `mrt-flower` repo, the 365-row
`data/processed/mart_daily_2025.json` goes up so the flower can be
viewed without re-running 3.6 GB, and the raw files stay out
(gitignored — anyone re-running downloads them with
`src/download_data.py`).
