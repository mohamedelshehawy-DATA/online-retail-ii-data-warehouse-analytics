# Online Retail II — Data Warehouse & Analytics

An end-to-end retail analytics project built with **Python, SQL Server, and Power BI**. The project follows the data journey from raw transaction files through data preparation and dimensional modeling to business-facing reporting.

## Project at a glance

| Layer / Stage | Main technology | Purpose |
|---|---|---|
| Data exploration & preparation | Python (Pandas) | Inspect source data, profile data quality, investigate duplicates and missing values, and prepare clean transaction data |
| Data warehouse & analytics | Microsoft SQL Server | Implement Bronze, Silver, and Gold layers, build a Star Schema, and create SQL views for analysis |
| BI & reporting | Power BI (DAX) | Build the semantic model, define business measures, and present interactive analytical pages |

## Dataset

The project uses the **Online Retail II** dataset, containing transaction records from December 2009 to December 2011.

The combined source contains **1,067,371 rows** across two source sheets. The analysis preserves the source's limitations and distinguishes candidate cancellations/adjustments from confirmed returns.

## Project journey

### 1. Python — Data Exploration & Preparation
- Loaded and combined the two Excel source sheets.
- Profiled the dataset, data types, missing values, and duplicate records.
- Investigated overlap between the source sheets and documented the duplicate-removal policy.
- Prepared cleaned data while preserving important business and data-quality flags.

### 2. SQL Server — Data Warehouse
Implemented a layered warehouse:
- **Bronze:** original source records retained for traceability.
- **Silver:** cleaned and standardized transaction data.
- **Gold:** dimensional model for analytical reporting.

The Gold layer uses a Star Schema with a transaction fact table and supporting dimensions for Product, Customer, Date, Country, and Transaction Category.

SQL views were developed for KPI summaries and monthly, product, customer, and country analysis.

### 3. Power BI — Semantic Model & Dashboard
- Connected Power BI to the Gold warehouse tables.
- Defined DAX measures for merchandise sales, orders, sold quantity, average order value, cancellation candidates, and time-based comparisons.
- Designed report pages for:
  - Executive Overview
  - Product Performance
  - Customer & Country Analysis

## Important analytical definitions

- **Gross Merchandise Sales** refers to merchandise sales before cancellation candidates.
- **Net Merchandise Sales Candidate** subtracts cancellation candidate amounts from gross merchandise sales.
- Cancellation metrics are **candidate indicators**, not confirmed return rates. The source does not provide a reliable original-invoice reference for every cancellation.
- Customer metrics that use identified customers exclude rows with missing Customer IDs.
- The source ends on **December 9, 2011**, so December 2011 is a partial month and should not be compared as a complete month.

## Repository structure

```text
.
├── README.md
├── python/
│   ├── 01_data_exploration.py
│   └── requirements.txt
├── sql/
│   └── README.md
├── powerbi/
│   └── README.md
└── docs/
    └── data-quality-decisions.md
```

The repository currently contains the project overview, a reusable Python profiling script, and technical documentation. The Power BI PBIP source files and reviewed SQL deployment scripts are the next artifacts to add. The raw workbook and local database/cache files are intentionally excluded.

## Data source

Online Retail II — UCI Machine Learning Repository / Kaggle distribution.

Please obtain the dataset from its original publisher or authorized distribution. The raw workbook is not included in this repository.

## Reproducibility & configuration

The SQL Server connection used during development points to a local database named `OnlineRetailDW`. Update server/database connection settings to match your environment.

Do not commit passwords, access tokens, local machine configuration, private customer data, or other secrets.

## Project status

The end-to-end workflow and analytical model have been developed. The repository is being populated in reviewed stages. The Power BI report should be opened and visually validated in Power BI Desktop before screenshots or final business insights are treated as final deliverables.

## Tools

**Python · Pandas · Microsoft SQL Server · T-SQL · Data Warehousing · Star Schema · Power BI · DAX**
