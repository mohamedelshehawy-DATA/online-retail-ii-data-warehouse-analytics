# Bronze to Silver — Transformation Discovery

Run [`01_profile_bronze_silver_transformation.sql`](01_profile_bronze_silver_transformation.sql) against the existing `OnlineRetailDW` database.

This is a **read-only diagnostic**. It does not change the data or database objects.

It returns eight result sets:

1. Bronze/Silver row counts, unmatched source-lineage keys, changed source fields, and missing-description flag mismatches.
2. Exact duplicate groups in Bronze (ignoring source-sheet/row lineage), including excess duplicate rows.
3. NULL/blank descriptions in Bronze compared with the Silver missing-description flag.
4. The actual placeholder value used for missing descriptions.
5. Transaction-category counts, invoice counts, quantities, amounts, negative/zero quantities, zero prices, and C-prefixed invoices.
6. A full-table check that `LineAmount = Quantity * Price`.
7. Transaction-category patterns by invoice prefix, quantity sign, and price.
8. Representative rows for each transaction category.

## Why this diagnostic comes first

The Bronze and Silver columns show the likely transformation outputs, but do not alone prove which Bronze rows were filtered, whether the filter was exact deduplication, or the complete transaction-classification rules. The diagnostic measures those facts from the existing database before a repeatable ETL is written.

**Do not modify or truncate Bronze, Silver, or Gold while this discovery step is in progress.**
