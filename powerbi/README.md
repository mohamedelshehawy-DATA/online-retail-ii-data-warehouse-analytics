# Power BI Report

The report is authored as a Power BI Project (PBIP) using a PBIR report definition and a TMDL semantic model.

## Report pages

1. **Executive Overview** — headline merchandise KPIs, monthly trend, growth indicators, cancellation-candidate context, and report notes.
2. **Product Performance** — product sales, quantities, contribution, and cancellation-candidate analysis.
3. **Customer & Country Analysis** — identified-customer and country-level performance.

## Semantic model

The model contains the Gold fact table and five dimensions:
- `gold FactRetailTransaction`
- `gold DimProduct`
- `gold DimCustomer`
- `gold DimDate`
- `gold DimCountry`
- `gold DimTransactionCategory`

## DAX measure groups

The model includes measures for:
- Gross merchandise sales, sales orders, sold quantity, known customers, and average order value
- Cancellation-candidate quantity, amount, ratios, and invoice counts
- Net merchandise sales candidate
- Previous-month, month-over-month, previous-year, and year-over-year metrics
- Product sales contribution
- Shipping/service, manual adjustment, accounting adjustment, operational adjustment, and zero-price transaction lines
- Top 10 product/customer ranking measures

## Important interpretation notes

- Cancellation metrics represent candidate transactions, not confirmed returns.
- Customer counts exclude the Unknown customer member.
- December 2011 is partial because the source ends on December 9, 2011.
- The PBIP model uses a local SQL Server data source during development. Update the Power Query `Sql.Database` server value to your own instance before refreshing.

## Opening the report

Open the `.pbip` file in Power BI Desktop. Local semantic-model cache and machine-specific settings are intentionally excluded from source control. A successful open does not guarantee that the SQL Server connection is available on another machine.
