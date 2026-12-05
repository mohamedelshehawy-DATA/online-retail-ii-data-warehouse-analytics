# Online Retail II — End-to-End Data Warehouse & Analytics

An end-to-end retail analytics portfolio project built with **Python, Microsoft SQL Server, and Power BI**. The work follows the dataset from initial exploration and data-quality assessment through a layered warehouse and Star Schema to an interactive Power BI report.

## Technology stack

| Tool | How it was used |
|---|---|
| **Python (Pandas)** | Read and combine the two Excel worksheets, profile data quality, investigate missing values and duplicates, and support data preparation |
| **Microsoft SQL Server (T-SQL)** | Implement Bronze, Silver, and Gold layers, dimensional modeling, fact/dimension relationships, validation checks, and analytical views |
| **Power BI (DAX)** | Build the semantic model, define business measures, and create report pages for executive, product, customer, and country analysis |

## Dataset

The project uses the Online Retail II dataset, containing two worksheets: `Year 2009-2010` and `Year 2010-2011`. The combined raw source contains **1,067,371 rows** and covers **December 1, 2009 through December 9, 2011**. The workbook is not committed; obtain it from the [UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/502/online+retail+ii) and provide its path locally.

## Project journey

### 1. Python — Data exploration and quality profiling

- Loaded the two source sheets and combined them for profiling.
- Reviewed data types, missing values, distinct identifiers, invoice dates, and duplicate records.
- Audited exact records shared by the two overlapping worksheets.
- Produced repeatable CSV summaries without modifying the source workbook.

Run the Python profiler from the repository root:

```bash
pip install -r python/requirements.txt
python python/01_data_exploration.py --input path/to/online_retail_II.xlsx
```

The script writes `sheet_profile.csv`, `column_quality.csv`, and `exact_duplicate_audit.csv` to `outputs/data_quality/`.

### 2. SQL Server — Layered data warehouse

The database is named `OnlineRetailDW` and follows a Bronze/Silver/Gold structure:

- **Bronze:** original source records are retained for traceability.
- **Silver:** exact duplicate rows are removed under the documented project policy; missing descriptions are flagged; missing Customer IDs are retained; transaction categories and line amounts are added.
- **Gold:** a Star Schema supports reporting, with `gold.FactRetailTransaction` and dimensions for Product, Customer, Date, Country, and Transaction Category.

The repository includes read-only SQL validation checks for row counts, foreign-key coverage, transaction-category distribution, and date coverage. The original database build scripts and analytical view definitions are not included yet; only SQL assets verified as belonging to this project are published.

### 3. Power BI — Semantic model, DAX, and reporting

The Power BI project is included as a PBIP source package under `powerbi/OnlineRetailDW_PBIP_Project.zip`. It contains the PBIR report definition and TMDL semantic model.

The report has three pages and 51 visuals:

1. **Executive Overview** — KPI cards, monthly trend, growth indicators, and cancellation-candidate context.
2. **Product Performance** — product sales, volume, contribution, and cancellation-candidate analysis.
3. **Customer & Country Analysis** — identified-customer and country performance.

The semantic model contains 24 DAX measures covering merchandise sales, orders, quantities, AOV, cancellation candidates, MoM/YoY comparisons, contribution, shipping/service, adjustments, and Top 10 rankings.

To open the report, extract the PBIP archive and open `dwh retail.pbip` in Power BI Desktop. Replace `YOUR_SQL_SERVER_INSTANCE` in the model's Power Query source with the SQL Server instance available in your environment, then refresh. The PBIP package excludes local cache and machine-specific settings.

## Dashboard preview

The screenshot below shows the **Executive Overview** page, including the headline KPIs, monthly merchandise sales trend, sales composition, and cancellation context.

![Online Retail II — Executive Overview dashboard](powerbi/screenshots/executive-overview.webp)


### Product Performance

![Online Retail II — Product Performance](powerbi/screenshots/product-performance.svg)

### Customer & Country Analysis

![Online Retail II — Customer & Country Analysis](powerbi/screenshots/customer-country-analysis.svg)

## Data quality decisions and business definitions

Detailed transformation decisions are documented in [`docs/data-quality-decisions.md`](docs/data-quality-decisions.md). Key points include:

- Bronze preserves the original rows; Silver applies exact-row deduplication using all eight source columns. Since the source has no stable invoice-line ID, identical repeated rows cannot always be proven erroneous.
- Missing Customer IDs are retained and mapped to an Unknown customer member; no identities are fabricated.
- Missing descriptions are represented as `Unknown` in Silver with a separate missing-description flag.
- Invoice and StockCode are identifiers, not numeric measures. Original StockCode values are retained while a normalized product identity is used for matching.
- Cancellation metrics are **candidate indicators, not confirmed return rates**, because the source lacks a reliable original-invoice reference for every cancellation.
- December 2011 is a partial month because the source ends on December 9, 2011.

## Repository structure

```text
.
├── README.md
├── docs/
│   ├── data-quality-decisions.md
│   └── project-architecture.md
├── python/
│   ├── 01_data_exploration.py
│   ├── README.md
│   └── requirements.txt
├── sql/
│   ├── README.md
│   └── validation_checks.sql
└── powerbi/
    ├── README.md
    └── OnlineRetailDW_PBIP_Project.zip
```

## Reproducibility and privacy

The SQL Server database used during development was local. Update the SQL Server instance name before refreshing Power BI. The raw workbook, local database files, cache files, credentials, and machine-specific settings are intentionally excluded.

## Project status

The repository includes Python profiling code, data-quality and architecture documentation, read-only SQL validation checks, and the Power BI PBIP source package. The SQL warehouse build scripts and analytical view definitions still need to be exported from the development database and reviewed before publishing. Power BI visuals should be visually validated in Power BI Desktop in the target environment.

**Tools:** Python · Pandas · SQL Server · T-SQL · Data Warehousing · Star Schema · Power BI · DAX
