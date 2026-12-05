# Python — Data Exploration & Quality Profiling

The Python stage uses Pandas to inspect the two worksheets in the Online Retail II workbook, profile missing values, review exact duplicates, and create reproducible quality summaries.

## Run

```bash
pip install -r python/requirements.txt
python python/01_data_exploration.py --input path/to/online_retail_II.xlsx
```

The script does not modify the source workbook. It writes three CSV files to `outputs/data_quality/`:

- `sheet_profile.csv`
- `column_quality.csv`
- `exact_duplicate_audit.csv`

The original Excel workbook is intentionally not committed to this repository. Obtain it from the official UCI source or the authorized dataset distribution and supply its path locally.
