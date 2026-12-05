# Data Quality Assessment & Transformation Decisions

This document records the project observations and the transformation policies used in the Online Retail II warehouse. It distinguishes measurable source issues from assumptions made for analytical modeling.

## Source profile

- Source workbook contains two worksheets: `Year 2009-2010` and `Year 2010-2011`.
- Combined raw volume: **1,067,371 rows**.
- Source coverage: **December 1, 2009 through December 9, 2011**.
- Source fields: Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer ID, and Country.

## Observed data-quality issues

| Issue | Raw observation |
|---|---:|
| Missing Customer IDs | 243,007 |
| Missing descriptions | 4,382 |
| Exact duplicate surplus occurrences in the combined source | 34,335 |
| Distinct exact records shared by both worksheets | 22,202 |
| Distinct StockCodes before product normalization | 5,305 |
| Countries | 43 |

The repeated records shared by the two worksheets occur in the overlapping period around December 1–9, 2010.

## Transformation policies

### Preserve raw data
The Bronze layer retains the original source records for traceability. Cleaning decisions are applied downstream.

### Exact duplicate handling
Silver removes exact duplicate rows using all eight original source columns. This is a documented project policy, not proof that every repeated row is erroneous: the source does not provide a stable invoice-line identifier to distinguish a repeated extract from two genuinely identical lines.

### Missing Customer IDs
Transactions with missing Customer IDs are retained. They map to an Unknown customer member in the dimensional model; no customer identity is fabricated.

### Missing descriptions
Missing descriptions are represented as `Unknown` in Silver, with a separate missing-description flag retained for analysis.

### Identifier and numeric handling
- Invoice and StockCode are treated as identifiers, not numeric measures.
- Original StockCode values are retained in the transaction data.
- A normalized StockCode is used for product identity matching.
- Unit Price precision is preserved; ETL does not force two-decimal rounding.
- Line Amount is calculated as Quantity × Price and stored at three-decimal precision.

### Transaction classification
Records are separated into Sales Candidate, Cancellation Return Candidate, Operational Adjustment Candidate, Zero Price Transaction, Accounting Adjustment, and C Invoice Exception.

A cancellation-looking invoice is not automatically treated as a confirmed return. The source lacks a reliable original-invoice reference for every cancellation. Therefore, cancellation ratios are labeled as candidate indicators, not confirmed return rates.

## Silver and Gold validation counts

| Dataset / table | Rows |
|---|---:|
| Bronze source records | 1,067,371 |
| Silver cleaned records | 1,033,036 |
| Gold FactRetailTransaction | 1,033,036 |
| DimProduct | 5,131 |
| DimCustomer | 5,943 (including Unknown) |
| DimDate | 740 (including Unknown) |
| DimCountry | 44 (including Unknown) |
| DimTransactionCategory | 6 |

## Reporting limitation

The final source date is **December 9, 2011**. December 2011 is a partial month; monthly growth comparisons should not present it as a complete month.
