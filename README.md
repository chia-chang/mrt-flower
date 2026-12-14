# A Year in Bloom: Taipei Metro in 365 Flowers

A dbt project that turns a year of Taipei Metro ridership into 365 flowers, one for each day.

→ [See the flowers](https://chia-chang.github.io/mrt-flower/web/)

## Overview
Taipei Metro shares how many people travel between every pair of stations, every hour. One year of this data is 12 large CSV files, about 3.6 GB. It is hard to read as a table, but easy to read as a picture.

The flower page is only the last step. The main part of this project is the **data pipeline**, built with **dbt**:
- The raw files are listed once in a **sources** file, so no SQL has a file path written inside it
- The data is cleaned in three layers: **staging → intermediate → marts**. Each layer has one job
- **Tests** check the rules the data must follow, for example "a year has one row per day"
- An **exposure** records the flower page as the final user of the data, so the lineage graph goes from the raw files all the way to the page

This is the same way I worked before: data in AWS, sources defined in yml files, clean tables built on top, and dashboards in Tableau. Here the database is DuckDB and the dashboard is a page I designed. The rule is the same: the page reads only one tested table, and every number on it can be traced back to the raw data.

## At a glance

<img src="docs/flower_page.png" alt="365 flowers, one for each day" width="840"/>

<img src="docs/lineage.png" alt="dbt lineage from the raw files to the flower page" width="840"/>

```mermaid
flowchart LR
    raw[(monthly OD CSVs)] --> src[source: metro.od_hourly]
    src --> stg_od[stg_metro__od_hourly]
    seed1[seed: holidays] --> stg_h[stg_reference__holidays]
    seed2[seed: rainfall_taipei] --> stg_r[stg_reference__rainfall]
    stg_od --> int_h[int_hourly_ridership]
    int_h --> int_p[int_daily_petals]
    int_h --> fct[fct_daily_ridership]
    int_p --> fct
    stg_h --> fct
    stg_r --> fct
    fct --> json[daily_ridership_YYYY.json]
    json --> web[exposure: flower page]
```

## How to read a flower

| Part | What it tells you | How it is calculated |
|---|---|---|
| Petals | How busy, and when? | 6 petals = 6 blocks of 3 hours, starting at 6 am and going clockwise. Bigger petal = more riders |
| Color | What kind of day? | Workday, weekend, or public holiday |
| Stem | Busier than usual? | Compared with a normal day of the same kind. Leans right if busier, left if quieter |
| Leaves | Did it rain? | 1 leaf = it rained, 2 leaves = heavy rain |
| Star | One big rush hour? | Busiest hour compared with an average hour. A sharper star means more people came at the same time |

## Key Decisions
Every part of the flower is a number, so each number needed a clear meaning before I wrote any SQL.

**A day starts at 6 am, not at midnight**
The last trains run after midnight. If a day started at 00:00, people going home late on Friday would count as Saturday. So trips from 00:00 to 05:59 belong to the day before.

**New Year's Eve needs a few hours of the next year**
The metro runs all night on Dec 31. To finish Dec 31's last petal, the pipeline keeps the trips from 00:00 to 05:59 on the next Jan 1. The final table still has exactly one row for each day of the year.

**"Busier than usual" compares a day with days of the same kind**
A Sunday always looks quiet next to a Monday, so comparing every day with the yearly average says very little. Workdays are compared with the same weekday, Saturdays with Saturdays, and Sundays with public holidays.

**The median, not the average**
A typhoon day or Lunar New Year can pull an average far away from a normal day. The median stays close to what a normal day looks like.

**Busiest hour ÷ average hour**
This answers one simple question: how many times busier is the rush hour than a normal hour? 1× means every hour was the same.

**One setting controls the year**
The year is a dbt variable, `var('year')`, not part of any model name. File paths, date filters and tests all use it. To build 2026, run the same command with `--vars 'year: 2026'`. Each year gets its own JSON file, and the page has a year switch.

**No Airflow**
New data comes out once a month, and the flowers are built once a year. One `dbt build` and two short scripts do the whole job, so a scheduling tool would add setup without making anything more reliable. If the page were updated every month, a scheduled GitHub Action would be the next step.

**Holidays and rainfall are seeds**
They are small tables (about 35 and 365 rows a year). Keeping them as seeds means they are saved in git and shown in the lineage graph, not hidden inside a script.

**Following dbt's naming style, with one exception**
Folders and file names follow dbt's recommended style: one staging folder per data source, `stg_<source>__<table>` names, and `fct_` for the final table. The exception: dbt suggests staging should only rename columns and fix types. My staging model also filters by date, because the raw data is large and filtering early makes every later step much faster.

## The Process

### Layers

| Layer | Model | One row = | What it does |
|---|---|---|---|
| source | `metro.od_hourly` | one station pair, one hour | Points to the CSV files in `data/raw/` |
| seed | `holidays` | one special day | Public holidays and make-up workdays |
| seed | `rainfall_taipei` | one day | Daily rain at Taipei weather station |
| staging | `stg_metro__od_hourly` | one station pair, one hour | Renames the Chinese column names, fixes types, keeps only the chosen year |
| staging | `stg_reference__holidays`, `stg_reference__rainfall` | one day | Fixes types, keeps only the chosen year |
| intermediate | `int_hourly_ridership` | one date, one hour | Adds up all stations into riders per hour |
| intermediate | `int_daily_petals` | one day | Splits each day into the 6 petals |
| marts | `fct_daily_ridership` | one day | Everything the page needs: petals, star, rain, holiday, and the "usual day" comparison |

Staging and intermediate models are views. The final model is a table.

### Tests
- **Column tests** in the yml files: `not_null`, `unique`, `accepted_values` (for example, day type must be `wk`, `we` or `nh`)
- **Rule tests** in `dbt/tests/`:
  - `assert_mart_has_full_year`: one row for each day of the year (365, or 366 in a leap year)
  - `assert_holidays_loaded_for_year`: stops the build if that year's holidays were not added, so flower colors cannot be wrong without anyone noticing
  - `assert_one_row_per_date_hour`: no date and hour appears twice
  - `assert_peak_ratio_at_least_1`: the busiest hour can never be smaller than the average hour
  - `assert_petal_total_close_to_daily_total`: the 6 petals and the day's total must be within 10% of each other

### Output
**`data/processed/daily_ridership_YYYY.json`**: one record for each day, made from `fct_daily_ridership` by `dbt/scripts/export_mart.py`. The page reads only these files, plus `years.json`, which lists the years that are ready.

## What the flowers show (2025)
- **Busiest day**: Dec 31, New Year's Eve
- **Calmest workdays**: Jan 24 (the last day before Lunar New Year), Dec 31, May 2 (the day after Labor Day) and Feb 8 (a make-up Saturday). There was almost no evening rush
- **Busiest days off**: Labor Day, Constitution Day and Retrocession Day. Not everyone had the day off, so some commuters still traveled

## Run it yourself

```bash
# 1. Set up Python
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# 2. Download one year of data into data/raw/
python src/download_data.py --year 2025

# 3. Build and test everything (run inside dbt/)
cd dbt
dbt build --profiles-dir . --vars 'year: 2025'

# 4. Save the final table as JSON for the page
python scripts/export_mart.py

# 5. Open the page (from the main folder)
cd ..
python3 -m http.server 8000
# then go to http://localhost:8000/web/
```

### Adding a new year
When a full year of data is out (for example 2026, in early 2027):
1. Add that year's holidays and make-up workdays to `dbt/seeds/holidays.csv`
2. `python src/download_rainfall.py --year 2026`
3. `python src/download_data.py --year 2026`
4. `cd dbt && dbt build --profiles-dir . --vars 'year: 2026'`
5. `python scripts/export_mart.py`, which adds 2026 to the page

If step 1 is forgotten, `assert_holidays_loaded_for_year` stops the build.

### Repository
```
mrt-flower/
├── data/
│   ├── raw/                     raw CSV files (not in git)
│   └── processed/               JSON files the page reads
├── dbt/
│   ├── models/
│   │   ├── staging/
│   │   │   ├── metro/           metro source + stg_metro__ model
│   │   │   └── reference/       holiday and rainfall models
│   │   ├── intermediate/        int_ models
│   │   ├── marts/               fct_daily_ridership
│   │   └── exposures.yml        the flower page
│   ├── macros/                  shared date range for the chosen year
│   ├── seeds/                   holidays, rainfall
│   ├── tests/                   rule tests
│   └── scripts/export_mart.py
├── src/
│   ├── download_data.py         downloads a year of metro data
│   └── download_rainfall.py     downloads a year of rain data
└── web/index.html               the flower page
```

## Data Sources
- Taipei Rapid Transit Corporation, hourly ridership between stations (Open Government Data License v1.0)
- Central Weather Administration CODiS, Taipei station (466920), daily rain
- Public holidays and make-up workdays: official government office calendar, Directorate-General of Personnel Administration

## Technologies Used
- dbt (dbt-core, dbt-duckdb)
- DuckDB
- Python (pandas, requests) for downloads and export
- HTML, CSS, SVG and JavaScript for the page


made with ✨ + 🌿 + 💛 by Chia Chang
