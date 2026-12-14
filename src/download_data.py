"""Download one year of Taipei Metro hourly OD data into data/raw/.

    python src/download_data.py              # 2025
    python src/download_data.py --year 2026

Reads the official file index (data/mrt_data_index.csv), checks that all
12 months of the year are listed, then downloads each month as
data/raw/mrt_od_YYYY_MM.csv. Months already downloaded are skipped, so the
script can be re-run safely after a broken connection.

The December file also carries the next year's Jan 1 early-morning hours,
which the last petal of Dec 31 needs, so no file from the next year is required.
"""
import argparse
from pathlib import Path

import pandas as pd
import requests

# Project paths
ROOT_DIR = Path(__file__).resolve().parent.parent
INDEX_PATH = ROOT_DIR / "data" / "mrt_data_index.csv"
RAW_DIR = ROOT_DIR / "data" / "raw"

# Target year
parser = argparse.ArgumentParser()
parser.add_argument("--year", type=int, default=2025)
YEAR = parser.parse_args().year

# Load the data index and select the target year
df = pd.read_csv(INDEX_PATH)
selected = df[df["西元年"] == YEAR].copy().sort_values("月")

print(f"Target year: {YEAR}")
print(f"Number of monthly datasets: {len(selected)}")

# --- Dataset Validation ---
expected_months = set(range(1, 13))
available_months = set(selected["月"])
missing_months = expected_months - available_months
duplicate_months = selected.duplicated(subset=["西元年", "月"]).sum()
missing_urls = (selected["URL"].fillna("").str.strip() == "").sum()

print("\n--- Dataset Validation ---")
print(f"Missing months: {sorted(missing_months)}")
print(f"Duplicate months: {duplicate_months}")
print(f"Missing URLs: {missing_urls}")

# Stop the pipeline if validation fails
if missing_months or duplicate_months or missing_urls:
    raise ValueError(
        "Dataset validation failed. If months are missing, the year is not "
        "complete yet, or data/mrt_data_index.csv needs to be refreshed."
    )
print("Validation passed.")

RAW_DIR.mkdir(parents=True, exist_ok=True)

# Download every month of the year
for _, row in selected.iterrows():
    month = int(row["月"])
    url = row["URL"].strip()

    # Use HTTPS for secure downloads
    if url.startswith("http://"):
        url = "https://" + url[7:]

    output_path = RAW_DIR / f"mrt_od_{YEAR}_{month:02d}.csv"
    temp_path = output_path.with_suffix(".csv.part")

    if output_path.exists():
        print(f"\nSkipping {output_path.name} (already downloaded)")
        continue

    print(f"\nDownloading: {output_path.name}")
    print(f"Source: {url}")

    # Download the file in chunks
    with requests.get(url, stream=True, timeout=(15, 120)) as response:
        response.raise_for_status()
        with open(temp_path, "wb") as file:
            for chunk in response.iter_content(chunk_size=1024 * 1024):
                if chunk:
                    file.write(chunk)

    # Rename the file after a successful download
    temp_path.replace(output_path)

    size_mb = output_path.stat().st_size / (1024 * 1024)
    print(f"Saved to: {output_path} ({size_mb:.2f} MB)")

print(f"\nAll 12 months of {YEAR} are in {RAW_DIR}")
