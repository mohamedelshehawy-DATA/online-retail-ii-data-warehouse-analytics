# SQL Analytics Improvements

These scripts align Gold reporting views with the Power BI Merchandise filter and correct monthly trend calculations. They change view definitions only; no Bronze, Silver, or Gold table rows are modified.

## Deployment order

1. Run `01_align_merchandise_sales_and_fix_mom.sql`.
2. Run `02_validate_merchandise_sales_and_mom.sql`.
3. Run `03_align_customer_country_kpis.sql`.
4. Run `04_validate_customer_country_kpis.sql`.

Test against a restored copy of `OnlineRetailDW` before applying any patch to the working database.

## What is corrected

- Monthly Sales, Executive KPI Summary, Customer Performance, and Country Performance now scope merchandise sales/cancellations to `ProductRole = 'Merchandise'`, matching the DAX measure definitions.
- MoM uses a continuous month spine from the date dimension, retaining months with no merchandise transactions so `LAG` cannot skip a calendar month.
- Percentage growth is NULL when month coverage is partial or prior-month sales are zero.
- Operational adjustment, zero-price, and accounting measures in the executive summary retain their category-based scope and are not silently filtered as merchandise.

## Validation

### Results shared from the existing OnlineRetailDW database

The project owner ran the patches in SSMS and provided these outputs:

| Validation | Direct | View | Difference |
|---|---:|---:|---:|
| Merchandise sales amount | 19,689,901.3270 | 19,689,901.3270 | 0.0000 |
| Sales orders | 39,583 | 39,583 | 0 |
| Known sales customers | 5,862 | 5,862 | 0 |
| Units sold | 11,188,701 | 11,188,701 | 0 |
| Cancellation amount candidate | 988,234.5300 | 988,234.5300 | 0.0000 |

The Customer Performance and Country Performance symmetric EXCEPT checks each returned 0 rows in both directions. The month-spine check returned 25 actual months, 25 expected months, and 0 missing months, from December 2009 through December 2011.

The results above were supplied by the project owner from the existing development database. They are not a clean-install test. The separate MoM edge-case validation result should still be captured before calling every check complete.

## Scope and limitations

These patches align reporting views; they do not implement the missing Bronze-to-Silver ETL transformation or reload data. The existing-database reconciliation results are recorded above. A clean-install rebuild and a recorded MoM edge-case check remain outstanding.
