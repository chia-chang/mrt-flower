# A Year in Bloom: Taipei Metro in 365 Flowers

A dbt project that turns a year of Taipei Metro ridership into 365 flowers, one for each day.

→ [See the flowers](https://chia-chang.github.io/mrt-flower/web/)

<img src="docs/flower_page.png" alt="365 flowers, one for each day" width="840"/>

## Overview
Taipei Metro publishes how many people travel between every pair of stations, every hour: 12 CSV files and about 3.6 GB a year. Hard to read as a table, easy to read as a picture.

The flower page is only the last step. The core of the project is a **dbt pipeline**: raw files are registered as **sources**, cleaned in **staging → intermediate → marts**, checked by **tests**, and the page is registered as an **exposure**, so the lineage runs from the raw files all the way to the page. It is the same pattern I used at work (AWS sources in yml, tested tables, Tableau on top), with DuckDB as the database and a page I designed as the dashboard.

## How to read a flower

| Part | What it tells you |
|---|---|
| Petals | Riders in six 3-hour blocks, clockwise from 6 am |
| Color | Workday, weekend or public holiday |
| Stem | Leans right if busier than a usual day of the same kind, left if quieter |
| Leaves | 1 leaf = rain, 2 leaves = heavy rain |
| Star | Sharper star = more of the day's riders came in one rush hour |

**What 2025 shows:** the busiest day was New Year's Eve. The calmest workdays were the day before Lunar New Year and the day after Labor Day, with almost no evening rush. Labor Day itself was the busiest day off, because not everyone had it off.

## The Pipeline

<img src="docs/lineage.png" alt="dbt lineage from the raw files to the flower page" width="840"/>

| Layer | Model | One row = | What it does |
|---|---|---|---|
| source | `metro.od_hourly` | station pair, hour | The monthly CSVs in `data/raw/` |
| seed | `holidays`, `rainfall_taipei` | day | Small reference tables kept in git |
| staging | `stg_metro__od_hourly` | station pair, hour | Renames the Chinese columns, fixes types, keeps the chosen year |
| staging | `stg_reference__holidays`, `stg_reference__rainfall` | day | Fixes types, keeps the chosen year |
| intermediate | `int_hourly_ridership` | date, hour | Adds up all stations |
| intermediate | `int_daily_petals` | day | Splits each day into 6 petals |
| mart | `fct_daily_ridership` | day | Everything the page needs |

`scripts/export_mart.py` saves the mart as `data/processed/daily_ridership_YYYY.json`, the only data the page reads.

**Tests (51).** Column tests (`not_null`, `unique`, `accepted_values`) plus five rule tests, for example: the mart has exactly one row per day of the year, the busiest hour is never below the average hour, and the build stops if that year's holidays were not added.

## Key Decisions

**Defining the numbers**
- **A day runs 6 am to 6 am.** Late trains run past midnight, so a Friday night ride home stays on Friday. On Dec 31 the pipeline borrows the next morning's hours to finish the last petal.
- **"Usual" means the same kind of day.** Workdays are compared with the same weekday, Saturdays with Saturdays, Sundays with holidays, using the median so a typhoon day does not move it.
- **Star = busiest hour ÷ average hour.** 1× would mean every hour was equally busy.

**Building the pipeline**
- **One setting controls the year.** `var('year')` drives file paths, date filters and tests, so 2026 is the same command with `--vars 'year: 2026'`.
- **dbt naming style, with one exception.** Staging also filters by date, because the raw data is large and filtering early speeds up every later step.
- **No Airflow.** The data is built once a year with one `dbt build`. A scheduler would add setup without adding reliability.

## Run it yourself

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python src/download_data.py --year 2025           # raw CSVs into data/raw/
cd dbt && dbt build --profiles-dir . --vars 'year: 2025'
python scripts/export_mart.py                     # mart to JSON
cd .. && python3 -m http.server 8000              # open localhost:8000/web/
```

<details>
<summary>Adding a new year</summary>

1. Add that year's holidays to `dbt/seeds/holidays.csv` (the build stops if you forget)
2. `python src/download_rainfall.py --year 2026`
3. `python src/download_data.py --year 2026`
4. `cd dbt && dbt build --profiles-dir . --vars 'year: 2026'`
5. `python scripts/export_mart.py`, which adds 2026 to the page's year switch
</details>

## Data Sources
- Taipei Rapid Transit Corporation, hourly ridership between stations (Open Government Data License v1.0)
- Central Weather Administration CODiS, Taipei station (466920)
- Public holidays: Directorate-General of Personnel Administration

## Technologies Used
dbt (dbt-core, dbt-duckdb) · DuckDB · Python (pandas, requests) · HTML, CSS, SVG, JavaScript


made with ✨ + 🌿 + 💛 by Chia Chang
