# SQL Server Data Warehouse

Database: `OnlineRetailDW`

The warehouse follows a layered architecture and dimensional model.

## Layers

### Bronze
- Stores the original source records.
- Retains source sheet and source row metadata for traceability.
- Raw source row count: **1,067,371**.

### Silver
- Applies exact-row deduplication according to the documented policy.
- Preserves missing Customer IDs and maps them downstream to an Unknown member.
- Replaces missing descriptions with `Unknown` while retaining a missing-description flag.
- Adds transaction classification and line amount.
- Clean row count: **1,033,036**.

### Gold
The reporting model is a Star Schema centered on `gold.FactRetailTransaction`.

| Table | Role | Rows |
|---|---|---:|
| `gold.FactRetailTransaction` | Fact | 1,033,036 |
| `gold.DimProduct` | Dimension | 5,131 |
| `gold.DimCustomer` | Dimension | 5,943 |
| `gold.DimDate` | Dimension | 740 |
| `gold.DimCountry` | Dimension | 44 |
| `gold.DimTransactionCategory` | Dimension | 6 |

## SQL analysis views

Analytical views developed for:
- Overall KPI summary
- Monthly sales and growth
- Year-over-year performance
- Product performance
- Customer performance
- Country performance

## Deployment notes

The SQL scripts for the OnlineRetailDW implementation are not yet included in this repository. They will be added after the original project scripts are gathered and reviewed. An available SQL export in the working files referenced a different Olist/EcommerceDW project and was intentionally excluded.

The original development database is named `OnlineRetailDW`. Configure your own SQL Server instance and database before running deployment scripts. Do not commit credentials or machine-specific connection strings.
