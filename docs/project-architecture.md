# End-to-End Project Architecture

```text
Online Retail II Excel workbook
            |
            v
Python / Pandas
- inspect the source sheets
- profile missing values and duplicates
- prepare and validate source data
            |
            v
SQL Server: OnlineRetailDW
- Bronze: raw source landing
- Silver: cleaned / classified transactions
- Gold: Star Schema
            |
            v
Power BI
- semantic model over Gold tables
- DAX measures for KPIs and time comparisons
- three report pages for business analysis
```

## Tool responsibilities

| Tool | Role |
|---|---|
| Python (Pandas) | Source profiling, data exploration, and preparation support |
| Microsoft SQL Server (T-SQL) | Layered data warehouse, dimensional modeling, and analytical SQL |
| Power BI (DAX) | Semantic model, business measures, and interactive reporting |

The pipeline is presented as a reproducible analytical workflow. The repository does not claim an automated production scheduler or a cloud deployment.
