"""Export the mart to the JSON the flower page reads.

Run from the dbt/ folder, with the venv activated, after `dbt build`:

    python scripts/export_mart.py

It reads fct_daily_ridership from dbt/mrt.duckdb, checks which year it holds, and writes
../data/processed/daily_ridership_YYYY.json (the repo's data/processed/) in the
flower's DATA.days shape: one entry per day with d (date), v (6 petal
buckets), h (holiday or null), r (daily rainfall mm), rh (wettest hour mm),
pk (peak ratio, the centre star), ph (peak hour), pv (peak trips).

It also rewrites data/processed/years.json, the list of years the page can show.
Each run only adds or replaces its own year, so earlier years stay as they are.
"""
import json
from pathlib import Path

import duckdb

DBT_DIR = Path(__file__).resolve().parent.parent   # mrt-flower/dbt
REPO_DIR = DBT_DIR.parent                          # mrt-flower
DB = DBT_DIR / "mrt.duckdb"
OUT_DIR = REPO_DIR / "data" / "processed"

con = duckdb.connect(str(DB), read_only=True)
rows = con.execute(
    """
    select date, v_06_09, v_09_12, v_12_15, v_15_18, v_18_21, v_21_24,
           holiday_name, holiday_type, rainfall_mm, rainfall_max_hourly_mm,
           peak_ratio, peak_hour, peak_trips
    from fct_daily_ridership
    order by date
    """
).fetchall()
con.close()

years = {r[0].year for r in rows}
if len(years) != 1:
    raise ValueError(f"fct_daily_ridership should hold exactly one year, found {sorted(years)}")
year = years.pop()

days = []
for (d, v1, v2, v3, v4, v5, v6, hname, htype, r, rh, pk, ph, pv) in rows:
    days.append(
        {
            "d": d.isoformat(),
            "v": [v1, v2, v3, v4, v5, v6],
            "h": {"name": hname, "type": htype} if hname else None,
            "r": r,
            "rh": rh,
            "pk": round(pk, 4),
            "ph": ph,
            "pv": pv,
        }
    )

OUT_DIR.mkdir(parents=True, exist_ok=True)
out = OUT_DIR / f"daily_ridership_{year}.json"
out.write_text(
    json.dumps(
        {
            "year": year,
            "sample": False,
            "hasRain": True,
            "light": 0.5,
            "heavy": 80,
            "heavyHour": 40,
            "days": days,
        },
        ensure_ascii=False,
    ),
    encoding="utf-8",
)

# years.json: every year that has a daily_ridership_YYYY.json, newest first
available = sorted(
    (int(p.stem.rsplit("_", 1)[1]) for p in OUT_DIR.glob("daily_ridership_*.json")),
    reverse=True,
)
(OUT_DIR / "years.json").write_text(json.dumps({"years": available}), encoding="utf-8")

print(f"Wrote {len(days)} days to {out}")
print(f"Years the page can show: {available}")
