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

The validation scripts reconcile the executive summary with a direct DAX-equivalent aggregate, compare customer/country views to independently grouped results, and check month continuity and growth behavior.

## Scope and limitations

These patches align reporting views; they do not implement the missing Bronze-to-Silver ETL transformation, reload data, or prove that the changes have run successfully on the developer's local SQL Server. Run the validation scripts on the database and retain the output as evidence.
