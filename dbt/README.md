# dbt project

The full write-up, pipeline diagram and run instructions are in the [main README](../README.md).

Quick start, from this folder:

```bash
dbt build --profiles-dir . --vars 'year: 2025'
python scripts/export_mart.py
```
