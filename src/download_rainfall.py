"""Download one year of daily rainfall at Taipei station into the dbt seed.

    python src/download_rainfall.py --year 2026

Source: Central Weather Administration (CWA) CODiS, station 466920 (Taipei).
Writes dbt/seeds/rainfall_taipei.csv. Rows for other years are kept, rows
for --year are replaced, so the seed holds every year the project has built.

Cleaning rules:
- CODiS reports a trace of rain as -9.8. A trace is below 0.5 mm, so it is
  stored as 0.0 (no leaf on the flower either way).
- A dry day can have no hourly maximum. It is stored as 0.0.
"""
import argparse
import calendar
import csv
from pathlib import Path

import requests

ROOT_DIR = Path(__file__).resolve().parent.parent
SEED_PATH = ROOT_DIR / "dbt" / "seeds" / "rainfall_taipei.csv"
API = "https://codis.cwa.gov.tw/api/station"
STATION = "466920"


def clean(x):
    if x is None or x < 0:
        return 0.0
    return float(x)


def fetch_month(year, month):
    last = calendar.monthrange(year, month)[1]
    form = {
        "date": f"{year}-{month:02d}-01T00:00:00.000+08:00",
        "type": "report_month",
        "stn_ID": STATION,
        "stn_type": "cwb",
        "start": f"{year}-{month:02d}-01T00:00:00",
        "end": f"{year}-{month:02d}-{last:02d}T00:00:00",
    }
    resp = requests.post(API, data=form, timeout=(15, 60))
    resp.raise_for_status()
    rows = []
    for day in resp.json()["data"][0]["dts"]:
        p = day["Precipitation"]
        rows.append(
            {
                "date": day["DataDate"][:10],
                "rainfall_mm": clean(p.get("Accumulation")),
                "rainfall_max_hourly_mm": clean(p.get("HourlyMaximum")),
            }
        )
    return rows


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--year", type=int, required=True)
    year = parser.parse_args().year

    new_rows = []
    for month in range(1, 13):
        new_rows += fetch_month(year, month)
        print(f"{year}-{month:02d}: {len(new_rows)} days so far")

    expected = 366 if calendar.isleap(year) else 365
    if len(new_rows) != expected:
        raise ValueError(f"Expected {expected} days for {year}, got {len(new_rows)}.")

    kept = []
    if SEED_PATH.exists():
        with open(SEED_PATH, newline="", encoding="utf-8") as f:
            kept = [r for r in csv.DictReader(f) if not r["date"].startswith(str(year))]

    rows = sorted(kept + new_rows, key=lambda r: r["date"])
    with open(SEED_PATH, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["date", "rainfall_mm", "rainfall_max_hourly_mm"])
        writer.writeheader()
        writer.writerows(rows)
    print(f"Wrote {len(new_rows)} days of {year} to {SEED_PATH} ({len(rows)} rows in total)")


if __name__ == "__main__":
    main()
