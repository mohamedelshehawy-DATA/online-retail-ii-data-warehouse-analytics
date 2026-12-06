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

## 5. Work required for a reproducible public release

1. Recover or recreate the exact Bronze-to-Silver transformation rules and SQL code.
2. Produce a single ordered SQL deployment set that creates all schemas, tables, keys, dimensions, facts, and views from a clean database.
3. Add row-count, duplicate, null-handling, and referential-integrity assertions to the deployment validation.
4. Export the latest PBIP project and confirm that the intended visuals exist on all three report pages.
5. Update README counts and screenshots from the final exported PBIP package.

Until those steps are complete, the repository should be described as a documented project with validation assets and dashboard previews—not as a one-click reproducible warehouse deployment.


## 6. SQL analytics patch validation evidence

The project owner subsequently ran the reporting-view patches against the existing `OnlineRetailDW` database and shared these SSMS outputs:

- Direct merchandise sales and the aligned aggregate view both returned **19,689,901.3270**, with a difference of **0.0000**.
- Sales orders matched at **39,583**.
- Known sales customers matched at **5,862**.
- Sold quantity matched at **11,188,701**.
- Merchandise cancellation amount candidate matched at **988,234.5300**, with a difference of **0.0000**.
- Customer Performance and Country Performance symmetric `EXCEPT` comparisons each returned **0 rows in both directions**.
- Month-spine validation returned **25 actual months**, **25 expected months**, and **0 missing months**, spanning **2009-12-01** to **2011-12-01**.

These results provide reconciliation evidence for the existing development database. They are not proof of a clean-install rebuild. The separate MoM edge-case validation result has not yet been captured in the evidence supplied for this audit. The Bronze-to-Silver transformation and fully reproducible ETL pipeline remain open work.
