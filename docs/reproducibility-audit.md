# Reproducibility & Asset Audit

This audit records what was present in the files and database inventory supplied during the project review. It is intended to prevent the public repository from claiming that an incomplete source package is fully reproducible.

## 1. Development database inventory

The user-provided SQL Server inventory returned these row counts:

| Object | Rows |
|---|---:|
| `bronze.OnlineRetailRaw` | 1,067,371 |
| `dbo.Bronze_Import` | 1,067,371 |
| `dbo.silver_online_retail_II` | 1,033,036 |
| `stg.OnlineRetail` | 1,033,036 |
| `silver.OnlineRetailClean` | 1,033,036 |
| `gold.FactRetailTransaction` | 1,033,036 |
| `gold.DimProduct` | 5,131 |
| `gold.DimCustomer` | 5,943 |
| `gold.DimDate` | 740 |
| `gold.DimCountry` | 44 |
| `gold.DimTransactionCategory` | 6 |
| `gold.ProductDescriptionVariant` | 8,796 |

The database also contains seven analytical views: Country Performance, Customer Performance, Monthly Sales, Monthly Sales Growth, Product Performance, Retail KPI Summary, and Year-over-Year Sales.

The source profile documents 43 business countries; the 44-row Gold country dimension includes the Unknown member.

## 2. SQL archive review

The original SQL archive contains three files:

| File | What it currently does | Reproducibility issue |
|---|---|---|
| `DWH_Retail1.sql` | Creates Bronze, Silver, and Gold schemas; runs inventory and row-count diagnostics | It does not build the full warehouse |
| `DWH_Retail2.sql` | Profiles source tables and loads `dbo.Bronze_Import` into `bronze.OnlineRetailRaw` after checking that the source has exactly 1,067,371 rows and the target is empty | The Bronze import table must already exist; no Bronze-to-Silver cleansing/classification pipeline is included |
| `DWH_Retail.sql` | Creates/uses the database, creates a staging table, loads staging from `dbo.silver_online_retail_II`, then builds parts of Gold and its analytical views | It references pre-existing `silver.OnlineRetailClean`, `gold.DimProduct`, and `gold.DimCustomer`; it creates `dw.DimProduct` rather than creating every required Gold dimension; it defines `gold.vw_YearOverYearSales` twice |

The scripts therefore represent the development process and assumptions, not a verified clean-install sequence. No script was executed as part of this audit.

## 3. Power BI asset review

The supplied semantic-model extract contains:

- 6 tables: one fact table and five dimensions
- 5 fact-to-dimension relationships
- 21 DAX measures

The supplied PBIR report extract contains:

- 3 page definitions
- 19 visual definition files under Executive Overview
- 0 visual definition files under Product Performance
- 0 visual definition files under Customer & Country Analysis

This count describes only the archive supplied for review. It may not match a newer version currently open in Power BI Desktop. The repository does not yet include a complete PBIP source package.

## 4. Dashboard image provenance

- `powerbi/executive-overview.jpg` is the Executive Overview screenshot supplied for the project.
- `powerbi/screenshots/product-performance.svg` is a static design preview using selected product data and cancellation examples available in the SQL review output.
- `powerbi/screenshots/customer-country-analysis.svg` is a static design preview based on verified customer metrics and available country/model fields. It does not show a fabricated top-country or top-customer ranking.

The two SVG files are portfolio previews, not live Power BI report exports.

## 5. Remaining work for full clean-install reproducibility

1. **Bronze-to-Silver transformation:** implemented and published in `sql/etl/`; reconciled against the existing Silver table and exercised with isolated synthetic SQL Server tests.
2. **Full database deployment:** still requires one ordered process that imports the source workbook and creates/populates all schemas, dimensions, facts, and views from a clean database. The current deployment ZIP creates empty schema and view objects only.
3. **End-to-end deployment assertions:** row-count, duplicate, null-handling, and referential-integrity checks must be integrated into the full clean-install process.
4. **Power BI package:** export the latest PBIP project and confirm the intended visuals exist on all report pages. A complete PBIP source package is not currently published.

The repository is a documented portfolio project with Python source profiling, SQL warehouse assets, validated reporting-view patches, a tested Bronze-to-Silver ETL procedure, and dashboard previews. It is **not yet a one-click clean-install warehouse deployment**.

## 6. SQL analytics patch validation evidence

The project owner subsequently ran the reporting-view patches against the existing `OnlineRetailDW` database and shared these SSMS outputs:

- Direct merchandise sales and the aligned aggregate view both returned **19,689,901.3270**, with a difference of **0.0000**.
- Sales orders matched at **39,583**.
- Known sales customers matched at **5,862**.
- Sold quantity matched at **11,188,701**.
- Merchandise cancellation amount candidate matched at **988,234.5300**, with a difference of **0.0000**.
- Customer Performance and Country Performance symmetric `EXCEPT` comparisons each returned **0 rows in both directions**.
- Month-spine validation returned **25 actual months**, **25 expected months**, and **0 missing months**, spanning **2009-12-01** to **2011-12-01**.

These results provide reconciliation evidence for the existing development database. They are not proof of a clean-install rebuild. The separate MoM edge-case validation result has not yet been captured in the evidence supplied for this audit. The Bronze-to-Silver transformation is now separately implemented and validated, but the full clean-install pipeline remains open.


## 7. Bronze-to-Silver ETL validation evidence

The project owner subsequently reconstructed the Bronze-to-Silver transformation in T-SQL and published the procedure under `sql/etl/`.

### Existing development database

The owner ran the candidate transformation against the existing `OnlineRetailDW` database and reported:

| Check | Result |
|---|---:|
| Bronze rows | 1,067,371 |
| Candidate rows | 1,033,036 |
| Existing Silver rows | 1,033,036 |
| Candidate keys missing in Silver | 0 |
| Silver keys missing in candidate | 0 |
| Matched-row value differences | 0 |
| Unclassified rows | 0 |

The owner also verified that all 34,335 removed Bronze rows belonged to exact-duplicate groups, no unique rows were removed, and no exact-duplicate groups remained in Silver. In every group, Silver retained the row with the lowest `BronzeRowID`. All 1,033,036 `LineAmount` values matched Quantity × Price. The 4,275 matched rows with missing descriptions were represented as `Unknown`, with zero other raw-column changes and zero missing-description flag mismatches.

### Isolated synthetic SQL Server test database

The owner exercised the procedure in a separate test database with synthetic records:

- Initial load: 3 Bronze rows, including one exact duplicate, produced 2 Silver rows.
- Incremental change: one source row was updated and one new source row inserted; the procedure updated 1 and inserted 1.
- Idempotent rerun: 0 additional inserts and 0 updates.
- Failure: an intentionally unclassified row produced error 51002; the run was logged as Failed and Silver remained unchanged.
- Recovery: after removing the deliberately invalid test row, the procedure succeeded with 0 inserts and 0 updates.

### Remaining deployment limits

The ETL script starts from populated Bronze and an existing Silver table. It does not import the Excel workbook, build the full database from scratch, or rebuild Gold. The deployment kit remains schema-and-views-only. The full clean-install workflow and complete PBIP report package remain open tasks.

All evidence above was supplied by the project owner from SSMS runs; this audit did not independently connect to the owner's SQL Server instance.
