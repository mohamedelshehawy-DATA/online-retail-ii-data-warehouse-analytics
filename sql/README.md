# SQL Server — Data Warehouse & Analytics

Database used during development: `OnlineRetailDW`.

The warehouse follows a layered architecture:

- **Bronze:** original source rows, including source sheet and source row metadata.
- **Silver:** cleaned and standardized rows, deduplicated under the documented exact-row policy, with missing-value flags, transaction classification, and line amount.
- **Gold:** dimensional model for analytical reporting.

## Gold Star Schema

The fact table is `gold.FactRetailTransaction`, related to:

- `gold.DimProduct`
- `gold.DimCustomer`
- `gold.DimDate`
- `gold.DimCountry`
- `gold.DimTransactionCategory`

## Analysis developed

SQL analysis covered the overall KPI summary, monthly sales and growth, year-over-year performance, product performance, customer performance, and country performance.

## Available SQL asset

[`validation_checks.sql`](validation_checks.sql) contains read-only checks for Gold row counts, unresolved dimension keys, transaction-category distribution, and date coverage. Run it after the Gold layer has been loaded.

## Deployment status

The original OnlineRetailDW build scripts and view definitions have not yet been added to this repository. A SQL export available in the working files belonged to a different Olist / EcommerceDW project and was deliberately excluded. Only SQL assets verified as belonging to this project will be committed.

The development database used a local SQL Server instance. Configure your own server and database before running scripts. Never commit credentials or machine-specific connection details.
