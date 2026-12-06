# Power BI — Semantic Model & Report

The project uses a Power BI semantic model over the Gold warehouse and a PBIR report definition.

## Semantic model

The supplied model extract contains these tables:

- `gold FactRetailTransaction`
- `gold DimProduct`
- `gold DimCustomer`
- `gold DimDate`
- `gold DimCountry`
- `gold DimTransactionCategory`

It defines **5 relationships**, connecting the fact table to each dimension, and **21 DAX measures**.

## DAX measure groups

The supplied TMDL model defines measures for:

- Gross merchandise sales, sales orders, sold quantity, known sales customers, and average order value
- Cancellation-candidate quantity, amount, ratios, and invoice counts
- Net merchandise sales candidate
- Previous-month sales, MoM growth, previous-year sales, and YoY growth
- Sales contribution
- Shipping/service, manual adjustment, accounting adjustment, operational adjustment, and zero-price transaction analysis

## PBIR report extract audit

The report archive supplied for review defines three pages:

1. Executive Overview
2. Product Performance
3. Customer & Country Analysis

In that specific archive, 19 visual definition files are present under Executive Overview. The other two page definitions are present but their `visuals` folders contain no visual JSON files. This may be an older or incomplete export compared with a more recent local report.

The repository currently does not contain a complete PBIP report/semantic-model package. It contains a screenshot and static dashboard preview assets only. Do not treat the preview SVGs as interactive Power BI report pages.

## Interpretation notes

- Cancellation metrics represent candidate transactions, not confirmed returns.
- Customer counts exclude the Unknown customer member.
- December 2011 is partial because the source ends on December 9, 2011.
- The development model uses a local SQL Server data source. Update the Power Query `Sql.Database` server value to your own instance before refreshing.

## Next steps before publishing the PBIP project

1. Export the latest PBIP project from Power BI Desktop.
2. Confirm that all intended visuals are present on all three pages.
3. Verify that the export includes the report definition and semantic-model TMDL files.
4. Remove local cache and machine-specific settings before committing the project package.
