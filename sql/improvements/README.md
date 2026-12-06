# SQL Analytics Improvements

This folder contains targeted, non-destructive fixes to the Gold analytical views.

## Deployment order

1. Review `01_align_merchandise_sales_and_fix_mom.sql`.
2. Run it in SSMS against the existing `OnlineRetailDW` database.
3. Run `02_validate_merchandise_sales_and_mom.sql` and inspect every result set.

## What the patch fixes

- `gold.vw_MonthlySales` now filters `ProductRole = 'Merchandise'`, matching the product-role filter used by the Power BI measures for Gross Merchandise Sales, Sales Orders, Sold Quantity, and Known Sales Customers.
- `gold.vw_MonthlySalesGrowth` now uses the continuous `gold.DimDate` month spine. A month without qualifying merchandise sales remains in the sequence with zero sales, so `LAG` cannot skip it and compare against a non-adjacent month.
- Month-over-month growth remains NULL if either the current or previous month is not fully covered by the source date range, or if previous-month sales are zero.

## Safety

The patch changes only two view definitions. It does not alter, truncate, reload, or delete any Bronze, Silver, or Gold table data.

## Scope

This patch aligns the monthly merchandise trend and its MoM calculation. It does not claim to rebuild the ETL pipeline. The original source-to-Silver transformation logic is still a separate engineering task because the archived scripts supplied so far load an already-prepared Silver source rather than defining the complete transformation from Bronze.
