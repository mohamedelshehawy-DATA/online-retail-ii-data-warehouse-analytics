# Online Retail II — End-to-End Data Warehouse & Analytics

An end-to-end retail analytics portfolio project built with **Python, Microsoft SQL Server, and Power BI**. The workflow covers source profiling, data-quality decisions, a layered warehouse, dimensional modeling, and business-facing analytics.

## Technology stack

| Tool | Role in this project |
|---|---|
| **Python / Pandas** | Inspect the two source worksheets, profile missing values and duplicates, and produce repeatable quality summaries |
| **SQL Server / T-SQL** | Store the Bronze, Silver, and Gold layers; implement dimensional structures, validation queries, and analytical views |
| **Power BI / DAX** | Model the Gold layer, define business measures, and present executive and analytical views |

## Dataset

The project uses the [Online Retail II dataset from the UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/502/online+retail+ii). The source workbook has two worksheets, `Year 2009-2010` and `Year 2010-2011`.

- Combined raw records: **1,067,371**
- Source date range: **December 1, 2009 – December 9, 2011**
- Source columns: Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer ID, and Country

The workbook is not committed to this repository. Download it from UCI and provide its local path when running the Python profiler.

## Project workflow

### 1. Python — Data exploration and quality profiling

The Python script:
- Loads the two source worksheets.
- Profiles row counts, invoice/product/country cardinality, missing values, and exact duplicates.
- Audits exact records shared by the two worksheets.
- Writes CSV summaries without modifying the original workbook.

Run from the repository root:

```bash
pip install -r python/requirements.txt
python python/01_data_exploration.py --input path/to/online_retail_II.xlsx
```

Outputs are written to `outputs/data_quality/`:
- `sheet_profile.csv`
- `column_quality.csv`
- `exact_duplicate_audit.csv`

### 2. SQL Server — Layered data warehouse

The database used during development is `OnlineRetailDW`.

| Layer | Purpose |
|---|---|
| **Bronze** | Retain raw source records and source-row metadata |
| **Silver** | Apply the documented exact-row deduplication policy, preserve missing Customer IDs, flag missing descriptions, and assign transaction categories |
| **Gold** | Provide a Star Schema for reporting through `FactRetailTransaction` and five dimensions |

Row counts observed in the development database:

| Table | Rows |
|---|---:|
| `bronze.OnlineRetailRaw` | 1,067,371 |
| `silver.OnlineRetailClean` | 1,033,036 |
| `gold.FactRetailTransaction` | 1,033,036 |
| `gold.DimProduct` | 5,131 |
| `gold.DimCustomer` | 5,943 (includes Unknown) |
| `gold.DimDate` | 740 (includes Unknown) |
| `gold.DimCountry` | 44 (includes Unknown) |
| `gold.DimTransactionCategory` | 6 |

The repository contains read-only validation queries in [`sql/validation_checks.sql`](sql/validation_checks.sql), a [schema-only SQL deployment kit](sql/OnlineRetailDW_Deployment_Kit.zip), and a separate [Bronze-to-Silver ETL package](sql/etl/README.md). The ZIP kit creates empty structures only; it does **not** import or transform data. The separately published ETL starts from a populated Bronze table and an existing Silver target. The historical development scripts still rely on pre-populated import/Silver objects and are not a clean-install sequence. See [the reproducibility audit](docs/reproducibility-audit.md).



#### SQL analytics validation — results reported from SSMS

The project owner ran the new view patches and shared these results from the existing `OnlineRetailDW` database:

| Check | Direct result | View result | Difference |
|---|---:|---:|---:|
| Merchandise sales amount | 19,689,901.3270 | 19,689,901.3270 | 0.0000 |
| Sales orders | 39,583 | 39,583 | 0 |
| Known sales customers | 5,862 | 5,862 | 0 |
| Units sold | 11,188,701 | 11,188,701 | 0 |
| Cancellation amount candidate | 988,234.5300 | 988,234.5300 | 0.0000 |

The symmetric comparison queries returned **0 rows in both directions** for Customer Performance and Country Performance. The month-spine check returned **25 actual months, 25 expected months, and 0 missing months**, spanning December 2009 through December 2011.

These are user-provided execution results from the existing development database, not an independently run clean-install test. The Bronze-to-Silver transformation is now published in `sql/etl/` and has been reconciled against the existing Silver table. A small isolated SQL Server test database also exercised initial load, insert, update, idempotent rerun, failure logging, and recovery. The ETL starts from a populated Bronze table and an existing Silver target; the full clean-install workflow, workbook import, Gold rebuild, and separate MoM edge-case validation remain open.

### 3. Power BI — Semantic model and reporting

The supplied semantic-model extract contains:
- One fact table and five dimensions
- **5 fact-to-dimension relationships**
- **21 DAX measures** covering merchandise sales, orders, quantity, customers, AOV, cancellation candidates, MoM/YoY, contribution, and adjustment categories

The supplied PBIR report extract defines three page names. In the copy reviewed for this repository, **19 visual definitions are present on Executive Overview; the Product Performance and Customer & Country Analysis page definitions contain no visual JSON files**. This may be an incomplete or older export compared with a later local Power BI Desktop version. The exact audit is documented in [`docs/reproducibility-audit.md`](docs/reproducibility-audit.md).

## Dashboard preview

### Executive Overview — screenshot from the report

![Online Retail II — Executive Overview](powerbi/executive-overview.jpg)

### Product Performance — static design preview

![Online Retail II — Product Performance](powerbi/screenshots/product-performance.svg)

### Customer & Country Analysis — static design preview

![Online Retail II — Customer & Country Analysis](powerbi/screenshots/customer-country-analysis.svg)

**Preview note:** Executive Overview is a screenshot from the report. The Product Performance and Customer & Country Analysis SVGs are static portfolio design previews based on the verified data points and available model fields; they are not screenshots of live Power BI pages and are not interactive reports.

## Data-quality decisions and business definitions

Detailed decisions are documented in [`docs/data-quality-decisions.md`](docs/data-quality-decisions.md). Key policies include:

- Bronze retains raw records; Silver removes exact duplicate rows using all eight source columns. Because the source has no stable invoice-line ID, identical repeated rows cannot always be proven erroneous.
- Missing Customer IDs are retained and map to an Unknown customer member; no customer identity is fabricated.
- Missing descriptions are represented as `Unknown` in Silver with a separate missing-description flag.
- Invoice and StockCode are identifiers, not numeric measures. Original StockCode values are retained while a normalized product identity is used for matching.
- Cancellation measures are **candidate indicators, not confirmed return rates**, because the source lacks a reliable original-invoice reference for every cancellation.
- December 2011 is partial because the source ends on December 9, 2011.

## Repository structure

```text
.
├── README.md
├── docs/
│   ├── data-quality-decisions.md
│   ├── project-architecture.md
│   └── reproducibility-audit.md
├── python/
│   ├── 01_data_exploration.py
│   ├── README.md
│   └── requirements.txt
├── sql/
│   ├── README.md
│   ├── OnlineRetailDW_Deployment_Kit.zip
│   ├── validation_checks.sql
│   ├── diagnostics/
│   │   ├── 01_profile_bronze_silver_transformation.sql
│   │   └── README.md
│   ├── etl/
│   │   ├── 01_bronze_to_silver_etl.sql
│   │   ├── 02_validate_bronze_silver_etl.sql
│   │   └── README.md
│   └── improvements/
│       ├── 01_align_merchandise_sales_and_fix_mom.sql
│       ├── 02_validate_merchandise_sales_and_mom.sql
│       ├── 03_align_customer_country_kpis.sql
│       ├── 04_validate_customer_country_kpis.sql
│       └── README.md
└── powerbi/
    ├── README.md
    ├── executive-overview.jpg
    └── screenshots/
        ├── product-performance.svg
        └── customer-country-analysis.svg
```

## Reproducibility and privacy

The development database used a local SQL Server instance. Update the Power Query server value in your own Power BI model before refreshing. The source workbook, database backup, credentials, local cache, and machine-specific settings are intentionally not included.

**Current publication status:** Python profiling code, documentation, SQL validation checks, dashboard preview assets, the schema-only SQL deployment kit, reporting-view patches, and the tested Bronze-to-Silver ETL procedure are published. The ETL requires a populated Bronze table and an existing Silver table; it does not import the workbook or rebuild Gold. A complete clean-install data pipeline and a verified, complete PBIP report package are not included yet.

**Tools:** Python · Pandas · SQL Server · T-SQL · Data Warehousing · Star Schema · Power BI · DAX


### SQL analytics improvements

The SQL analytics patches in [`sql/improvements/`](sql/improvements/) align monthly, executive, customer, and country reporting views to the Power BI merchandise definition. The shared SSMS results show successful sales/KPI reconciliation, zero customer/country comparison differences, and a complete 25-month calendar spine.


### Customer and Country KPI alignment

The deployment order, validation evidence, and remaining limitations are recorded in [`sql/improvements/README.md`](sql/improvements/README.md).


### Bronze-to-Silver ETL diagnostics

The read-only [transformation profiler](sql/diagnostics/01_profile_bronze_silver_transformation.sql) measures source-lineage retention, duplicate patterns, missing-description handling, transaction-category rules, and LineAmount consistency. It does not modify the database. The repeatable load is published separately in [`sql/etl/`](sql/etl/README.md).
