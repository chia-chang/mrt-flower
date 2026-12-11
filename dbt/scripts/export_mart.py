"""Export the mart to the JSON the flower HTML reads.

Run from the dbt/ folder, with the venv activated, after `dbt run`:

    python scripts/export_mart.py

It reads mart_daily_2025 from dbt/mrt_2025.duckdb and writes
../data/processed/mart_daily_2025.json (the repo's data/processed/) in the flower's DATA.days shape:
one entry per day with d (date), v (6 petal buckets), h (holiday or
null), r (daily rainfall mm), rh (wettest hour mm), pk (peak ratio,
the centre star), ph (peak hour), pv (peak trips).

The HTML then reads this file instead of having the numbers baked in.
"""
import json
from pathlib import Path

import duckdb

DBT_DIR = Path(__file__).resolve().parent.parent   # mrt-flower/dbt
REPO_DIR = DBT_DIR.parent                          # mrt-flower
DB = DBT_DIR / "mrt_2025.duckdb"
OUT = REPO_DIR / "data" / "processed" / "mart_daily_2025.json"

con = duckdb.connect(str(DB), read_only=True)
rows = con.execute(
    """
    select date, v_06_09, v_09_12, v_12_15, v_15_18, v_18_21, v_21_24,
           holiday_name, holiday_type, rainfall_mm, rainfall_max_hourly_mm,
           peak_ratio, peak_hour, peak_trips
    from mart_daily_2025
    order by date
    """
).fetchall()
con.close()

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

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(
    json.dumps(
        {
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
print(f"Wrote {len(days)} days to {OUT}")
