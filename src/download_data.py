from pathlib import Path
import pandas as pd
import requests

# Project paths
ROOT_DIR = Path(__file__).resolve().parent.parent
INDEX_PATH = ROOT_DIR / "data" / "mrt_data_index.csv"

# Target year
YEAR = 2025

# Load the data index
df = pd.read_csv(INDEX_PATH)

# Select the target year and January of the following year
selected = df[
    (df["西元年"] == YEAR)
    | (
        (df["西元年"] == YEAR + 1)
        & (df["月"] == 1)
    )
].copy()

# Sort by year and month
selected = selected.sort_values(["西元年", "月"])

# Display the selected months
print(f"Target year: {YEAR}")
print(f"Number of monthly datasets: {len(selected)}")

print("\nSelected months:")
print(selected[["西元年", "月"]].to_string(index=False))

# Define the expected months
expected_months = {
    (YEAR, month) for month in range(1, 13)
}
expected_months.add((YEAR + 1, 1))

# Identify available months
available_months = set(
    zip(selected["西元年"], selected["月"])
)

# Check for missing months
missing_months = expected_months - available_months

# Check for duplicate months
duplicate_months = selected.duplicated(
    subset=["西元年", "月"]
).sum()

# Check for missing URLs
missing_urls = (
    selected["URL"].fillna("").str.strip() == ""
).sum()

# Display validation results
print("\n--- Dataset Validation ---")
print(f"Expected months: {len(expected_months)}")
print(f"Available months: {len(available_months)}")
print(f"Missing months: {sorted(missing_months)}")
print(f"Duplicate months: {duplicate_months}")
print(f"Missing URLs: {missing_urls}")

# Stop the pipeline if validation fails
if missing_months or duplicate_months or missing_urls:
    raise ValueError("Dataset validation failed.")

print("Validation passed.")

# Define the raw data directory
RAW_DIR = ROOT_DIR / "data" / "raw"
RAW_DIR.mkdir(parents=True, exist_ok=True)

# Select the first monthly dataset
row = selected.iloc[0]

year = int(row["西元年"])
month = int(row["月"])
url = row["URL"].strip()

# Use HTTPS for secure downloads
if url.startswith("http://"):
    url = "https://" + url[7:]

# Define the output file
filename = f"mrt_od_{year}_{month:02d}.csv"
output_path = RAW_DIR / filename
temp_path = output_path.with_suffix(".csv.part")

print(f"\nDownloading: {filename}")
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

# Display the downloaded file size
size_mb = output_path.stat().st_size / (1024 * 1024)

print("Download completed.")
print(f"Saved to: {output_path}")
print(f"File size: {size_mb:.2f} MB")