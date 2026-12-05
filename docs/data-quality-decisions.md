# Data Quality Assessment & Transformation Decisions

This document records the decisions applied to the Online Retail II dataset. It distinguishes source observations from assumptions made for analytical modeling.

## Source profile

- Two Excel sheets: `Year 2009-2010` and `Year 2010-2011`.
- Combined raw volume: **1,067,371 rows**.
- Source period: **2010-12-01?** No — the source coverage is **2009-12-01 through 2011-12-09**.
- Source fields: Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer ID, Country.

## Observed data-quality issues

| Issue | Raw observations |
|---|---:|
| Missing Customer IDs | 243,007 |
| Missing descriptions | 4,382 |
| Exact duplicate surplus occurrences across the combined source | 34,335 |
| Distinct exact records shared by both sheets | 22,202 |
| Distinct StockCodes before product normalization | 5,305 |
| Countries | 43 |

The duplicated records across the sheets are concentrated in the overlap period around December 1–9, 2010.

## Transformation policies

### 1. Preserve raw data
The Bronze layer retains the original source records for traceability. Cleaning decisions are applied downstream.

### 2. Exact duplicate handling
Silver removes exact duplicate rows using the eight original source columns. This is a documented project policy, not proof that every repeated row is erroneous: the source does not provide a stable invoice-line identifier to distinguish a repeated extract from two genuinely identical lines.

### 3. Missing Customer IDs
Transactions with missing Customer IDs are retained. They map to an Unknown customer member in the dimensional model; no customer identity is fabricated.

### 4. Missing descriptions
Missing descriptions are represented as `Unknown` in Silver, with a separate missing-description flag retained for analysis.

### 5. Identifier and numeric handling
- Invoice and StockCode are treated as identifiers, not numeric measures.
- Original StockCode values are retained in the transaction data.
- A normalized StockCode is used for product identity matching.
- Unit Price precision is preserved; ETL does not force two-decimal rounding.
- Line Amount is calculated as Quantity × Price and stored at three-decimal precision.

### 6. Transaction classification
Records are separated into analytical categories, including Sales Candidate, Cancellation Return Candidate, Operational Adjustment Candidate, Zero Price Transaction, Accounting Adjustment, and C Invoice Exception.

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

## Known reporting limitation

The final source date is **December 9, 2011**. December 2011 is therefore a partial month; month-over-month and year-over-year comparisons should not present it as a complete month.
