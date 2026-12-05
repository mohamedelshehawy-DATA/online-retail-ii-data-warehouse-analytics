"""
Online Retail II — Data Exploration & Quality Profiling
=======================================================
Run:
    python python/01_data_exploration.py --input online_retail_II.xlsx

Outputs are written to outputs/data_quality/.
The script does not modify the source workbook.
"""

from __future__ import annotations

import argparse
from pathlib import Path
import sys

import pandas as pd


SOURCE_COLUMNS = [
    "Invoice",
    "StockCode",
    "Description",
    "Quantity",
    "InvoiceDate",
    "Price",
    "Customer ID",
    "Country",
]

SOURCE_SHEETS = ["Year 2009-2010", "Year 2010-2011"]


def load_source(path: Path) -> dict[str, pd.DataFrame]:
    """Load the two source sheets without changing their original values."""
    if not path.exists():
        raise FileNotFoundError(f"Input workbook was not found: {path}")

    sheets: dict[str, pd.DataFrame] = {}
    for sheet in SOURCE_SHEETS:
        frame = pd.read_excel(path, sheet_name=sheet, engine="openpyxl")
        missing = sorted(set(SOURCE_COLUMNS) - set(frame.columns))
        if missing:
            raise ValueError(f"Sheet '{sheet}' is missing columns: {missing}")
        sheets[sheet] = frame[SOURCE_COLUMNS].copy()

    return sheets


def profile_sheets(sheets: dict[str, pd.DataFrame]) -> pd.DataFrame:
    """Create a compact row-level profile for each input sheet."""
    rows = []
    for name, frame in sheets.items():
        dates = pd.to_datetime(frame["InvoiceDate"], errors="coerce")
        rows.append(
            {
                "source_sheet": name,
                "row_count": len(frame),
                "distinct_invoices": frame["Invoice"].nunique(dropna=True),
                "distinct_stock_codes": frame["StockCode"].nunique(dropna=True),
                "distinct_countries": frame["Country"].nunique(dropna=True),
                "missing_customer_id": int(frame["Customer ID"].isna().sum()),
                "missing_description": int(frame["Description"].isna().sum()),
                "exact_duplicate_occurrences": int(frame.duplicated(SOURCE_COLUMNS).sum()),
                "min_invoice_date": dates.min(),
                "max_invoice_date": dates.max(),
            }
        )
    return pd.DataFrame(rows)


def profile_columns(combined: pd.DataFrame) -> pd.DataFrame:
    """Report missingness, uniqueness, and pandas data types by column."""
    rows = []
    for column in combined.columns:
        series = combined[column]
        rows.append(
            {
                "column": column,
                "data_type": str(series.dtype),
                "row_count": len(series),
                "missing_count": int(series.isna().sum()),
                "missing_pct": round(series.isna().mean() * 100, 3),
                "distinct_non_null": int(series.nunique(dropna=True)),
            }
        )
    return pd.DataFrame(rows)


def audit_exact_duplicates(sheets: dict[str, pd.DataFrame]) -> tuple[pd.DataFrame, int]:
    """
    Audit exact duplicates across source records.

    The overlap count is the number of distinct exact rows appearing in both
    sheets. This is an audit indicator; it does not prove that a repeated row
    is an erroneous business transaction.
    """
    first = sheets[SOURCE_SHEETS[0]].drop_duplicates(SOURCE_COLUMNS)
    second = sheets[SOURCE_SHEETS[1]].drop_duplicates(SOURCE_COLUMNS)

    overlap = first.merge(
        second,
        how="inner",
        on=SOURCE_COLUMNS,
        validate="many_to_many",
    )

    combined = pd.concat(list(sheets.values()), ignore_index=True)
    audit = combined.loc[
        combined.duplicated(SOURCE_COLUMNS, keep=False),
        SOURCE_COLUMNS,
    ].copy()

    audit.insert(0, "duplicate_group_size", audit.groupby(SOURCE_COLUMNS, dropna=False)[SOURCE_COLUMNS[0]].transform("size"))
    return audit, len(overlap)


def main() -> int:
    parser = argparse.ArgumentParser(description="Profile the Online Retail II workbook.")
    parser.add_argument(
        "--input",
        type=Path,
        default=Path("online_retail_II.xlsx"),
        help="Path to the Online Retail II Excel workbook.",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("outputs/data_quality"),
        help="Directory for CSV profiling outputs.",
    )
    args = parser.parse_args()

    try:
        sheets = load_source(args.input)
        combined = pd.concat(sheets.values(), ignore_index=True)
        sheet_profile = profile_sheets(sheets)
        column_profile = profile_columns(combined)
        duplicate_audit, cross_sheet_overlap = audit_exact_duplicates(sheets)

        args.output_dir.mkdir(parents=True, exist_ok=True)
        sheet_profile.to_csv(args.output_dir / "sheet_profile.csv", index=False)
        column_profile.to_csv(args.output_dir / "column_quality.csv", index=False)
        duplicate_audit.to_csv(args.output_dir / "exact_duplicate_audit.csv", index=False)

        print("ONLINE RETAIL II — DATA QUALITY PROFILE")
        print(f"Combined rows: {len(combined):,}")
        print(f"Distinct invoices: {combined['Invoice'].nunique(dropna=True):,}")
        print(f"Distinct stock codes: {combined['StockCode'].nunique(dropna=True):,}")
        print(f"Distinct countries: {combined['Country'].nunique(dropna=True):,}")
        print(f"Missing Customer IDs: {combined['Customer ID'].isna().sum():,}")
        print(f"Missing descriptions: {combined['Description'].isna().sum():,}")
        print(f"Exact duplicate occurrences: {combined.duplicated(SOURCE_COLUMNS).sum():,}")
        print(f"Distinct exact rows shared by both sheets: {cross_sheet_overlap:,}")
        print(f"Outputs: {args.output_dir.resolve()}")

    except (FileNotFoundError, ValueError, ImportError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
