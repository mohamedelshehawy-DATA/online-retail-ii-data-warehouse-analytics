# Bronze-to-Silver ETL

This folder contains the repeatable Bronze-to-Silver load for the Online Retail II warehouse.

## Files

- `01_bronze_to_silver_etl.sql` — creates the audit table and the `silver.usp_LoadOnlineRetailClean` procedure.
- `02_validate_bronze_silver_etl.sql` — read-only post-run validation and audit-history queries.

## Prerequisites

Run this only after the database and the following tables already exist:

- `bronze.OnlineRetailRaw`
- `silver.OnlineRetailClean`

The source tables must use the project columns and source-key constraints:

- Bronze row identity: `BronzeRowID`
- Silver row identity: `SilverRowID`
- Source lineage: `SourceSheet`, `SourceRowNumber`
- The pair `SourceSheet + SourceRowNumber` is unique in each table.

The deployment kit in `sql/OnlineRetailDW_Deployment_Kit.zip` creates empty database objects; it does not import the UCI workbook into Bronze. Load Bronze separately before running this ETL.

## Install

1. Back up or restore the database to a test SQL Server instance.
2. Open `01_bronze_to_silver_etl.sql` in SSMS.
3. Confirm the target database name near the top is correct.
4. Execute the script. It creates `audit.ETLRunLog` (if absent) and creates/updates the stored procedure.

## Run modes

### Dry run — default and recommended first

```sql
EXEC silver.usp_LoadOnlineRetailClean @ApplyChanges = 0;
```

This builds the candidate, validates it, compares it to Silver, and logs a successful run. It does not insert or update Silver rows.

### Apply changes

```sql
EXEC silver.usp_LoadOnlineRetailClean @ApplyChanges = 1;
```

Review the dry-run counts first. Apply mode updates changed source keys and inserts new source keys. It deliberately does **not** delete Silver rows that are missing from the current Bronze candidate; such rows are reported in `RowsOnlyInSilver` for review.

Do not run concurrent executions of this procedure. Schedule one run at a time.

## Transformation rules implemented

1. Exact duplicates are identified using all eight original source columns: Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer ID, and Country.
2. The first row by ascending `BronzeRowID` is retained.
3. NULL descriptions become `Unknown`; `DescriptionWasMissing` is set to 1. Blank-only descriptions are not transformed by the current procedure because that behavior was not established by the full-table reconciliation.
4. Transaction categories are assigned using the validated project rules:
   - Accounting Adjustment
   - C Invoice Exception
   - Cancellation Return Candidate
   - Operational Adjustment Candidate
   - Sales Candidate
   - Zero Price Transaction
5. `LineAmount` is calculated as `Quantity * Price`, stored as `DECIMAL(19,4)`.
6. Any row classified as `UNCLASSIFIED` stops the ETL before Silver DML is committed.

The word “Candidate” is intentional. The transaction pattern alone does not prove the commercial meaning of every cancellation or adjustment.

## Audit logging

Each valid run creates an `audit.ETLRunLog` record. Successful execution status is written in the same transaction as Silver changes. If ETL work fails, Silver changes are rolled back and the run is logged as Failed outside that rolled-back transaction.

A NULL `@ApplyChanges` argument or a call inside an existing transaction is rejected before a run record is created.

## Validation evidence

The project owner supplied the following execution results:

### Existing development database

A full dry run reproduced the current Silver table:

| Check | Result |
|---|---:|
| Bronze rows | 1,067,371 |
| Candidate rows | 1,033,036 |
| Existing Silver rows | 1,033,036 |
| Candidate rows missing in Silver | 0 |
| Silver rows missing in candidate | 0 |
| Rows with value differences | 0 |
| Unclassified rows | 0 |

The duplicate investigation found 34,335 removed Bronze rows, all belonging to exact-duplicate groups; 0 removed rows were unique, and 0 exact-duplicate groups remained in Silver. The retained Silver lineage matched the first Bronze row (lowest `BronzeRowID`) in every duplicate group.

For matched rows, 4,275 missing descriptions were converted to `Unknown`; other raw-column changes, unexpected description changes, and missing-description flag mismatches were all 0. All 1,033,036 Silver `LineAmount` values matched Quantity × Price.

### Isolated synthetic test database

The procedure was also tested in a separate small test database:

- Initial load: 3 Bronze rows (including one exact duplicate) produced 2 Silver rows.
- Incremental test: one existing Bronze row was modified and one new row was added; the ETL updated 1 row and inserted 1 row.
- Idempotency test: the next run reported 0 inserts and 0 updates.
- Failure test: an intentionally unclassified row raised error 51002, was logged as Failed, and did not change Silver.
- Recovery test: after removing the intentionally invalid test row, a later run succeeded with 0 inserts and 0 updates.

These are execution results supplied by the project owner from the existing development database and an isolated synthetic SQL Server test database. They are not an independently executed clean-install test on a new server.

## Important limitations

- The procedure starts from a populated Bronze table. It does not import the Excel workbook.
- It does not rebuild the Gold fact or dimension tables.
- It does not delete Silver rows missing from Bronze; review `RowsOnlyInSilver` before deciding on a deletion policy.
- The initial source load, full Gold rebuild, and complete PBIP report package are outside this script.
