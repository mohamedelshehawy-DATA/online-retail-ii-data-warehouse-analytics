/*
    Online Retail II - Customer, Country and KPI Merchandise Alignment
    Aligns sales/cancellation measures to ProductRole = 'Merchandise',
    consistent with the Power BI DAX measures.

    Operational, zero-price and accounting categories are deliberately
    retained without a merchandise restriction in the executive summary.
    No warehouse table data is changed.
*/
USE [OnlineRetailDW];
GO

/* 1. Executive KPI summary */
CREATE OR ALTER VIEW [gold].[vw_RetailKPI_Summary]
AS
SELECT
    SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
              AND P.[ProductRole] = N'Merchandise'
             THEN F.[LineAmount] ELSE 0 END) AS [SalesAmountCandidate],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                         AND P.[ProductRole] = N'Merchandise'
                        THEN F.[InvoiceNumber] END) AS [SalesOrders],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                         AND P.[ProductRole] = N'Merchandise'
                         AND F.[CustomerKey] <> 0
                        THEN F.[CustomerKey] END) AS [KnownSalesCustomers],
    SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
              AND P.[ProductRole] = N'Merchandise'
             THEN F.[Quantity] ELSE 0 END) AS [SoldQuantity],
    SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
              AND P.[ProductRole] = N'Merchandise'
              AND F.[CustomerKey] = 0
             THEN 1 ELSE 0 END) AS [SalesRowsWithUnknownCustomer],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                         AND P.[ProductRole] = N'Merchandise'
                         AND F.[CustomerKey] = 0
                        THEN F.[InvoiceNumber] END) AS [SalesInvoicesWithUnknownCustomer],
    CAST(
        SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                  AND P.[ProductRole] = N'Merchandise'
                 THEN F.[LineAmount] ELSE 0 END)
        /
        NULLIF(COUNT(DISTINCT CASE
            WHEN TC.[TransactionCategory] = N'Sales Candidate'
             AND P.[ProductRole] = N'Merchandise'
            THEN F.[InvoiceNumber] END), 0)
        AS DECIMAL(19,2)
    ) AS [AverageOrderValueCandidate],

    COUNT(DISTINCT CASE
        WHEN TC.[TransactionCategory] = N'Cancellation Return Candidate'
         AND P.[ProductRole] = N'Merchandise'
        THEN F.[InvoiceNumber] END) AS [CancellationInvoices],
    -SUM(CASE
        WHEN TC.[TransactionCategory] = N'Cancellation Return Candidate'
         AND P.[ProductRole] = N'Merchandise'
        THEN F.[Quantity] ELSE 0 END) AS [CancellationQuantityCandidate],
    -SUM(CASE
        WHEN TC.[TransactionCategory] = N'Cancellation Return Candidate'
         AND P.[ProductRole] = N'Merchandise'
        THEN F.[LineAmount] ELSE 0 END) AS [CancellationAmountCandidate],

    -- Other transaction categories retain their original non-merchandise scope.
    SUM(CASE WHEN TC.[TransactionCategory] = N'Operational Adjustment Candidate'
             THEN -F.[Quantity] ELSE 0 END) AS [OperationalAdjustmentQuantity],
    COUNT(CASE WHEN TC.[TransactionCategory] = N'Zero Price Transaction'
               THEN 1 END) AS [ZeroPriceRows],
    SUM(CASE WHEN TC.[TransactionCategory] = N'Accounting Adjustment'
             THEN F.[LineAmount] ELSE 0 END) AS [AccountingAdjustmentAmount]
FROM [gold].[FactRetailTransaction] AS F
INNER JOIN [gold].[DimProduct] AS P
    ON F.[ProductKey] = P.[ProductKey]
INNER JOIN [gold].[DimTransactionCategory] AS TC
    ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey];
GO

/* 2. Customer performance — merchandise sales and cancellation only. */
CREATE OR ALTER VIEW [gold].[vw_CustomerPerformance]
AS
SELECT
    C.[CustomerID],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                        THEN F.[InvoiceNumber] END) AS [TotalOrders],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                        THEN F.[ProductKey] END) AS [DistinctProducts],
    SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
             THEN F.[Quantity] ELSE 0 END) AS [UnitsPurchased],
    SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
             THEN F.[LineAmount] ELSE 0 END) AS [GrossSales],
    -SUM(CASE WHEN TC.[TransactionCategory] = N'Cancellation Return Candidate'
              THEN F.[LineAmount] ELSE 0 END) AS [CancellationAmount],
    SUM(CASE WHEN TC.[TransactionCategory] IN
                  (N'Sales Candidate', N'Cancellation Return Candidate')
             THEN F.[LineAmount] ELSE 0 END) AS [NetSalesCandidate]
FROM [gold].[FactRetailTransaction] AS F
INNER JOIN [gold].[DimCustomer] AS C
    ON F.[CustomerKey] = C.[CustomerKey]
INNER JOIN [gold].[DimProduct] AS P
    ON F.[ProductKey] = P.[ProductKey]
INNER JOIN [gold].[DimTransactionCategory] AS TC
    ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey]
WHERE F.[CustomerKey] <> 0
  AND P.[ProductRole] = N'Merchandise'
GROUP BY C.[CustomerID];
GO

/* 3. Country performance — merchandise sales and cancellation only. */
CREATE OR ALTER VIEW [gold].[vw_CountryPerformance]
AS
SELECT
    C.[CountryName],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                        THEN F.[InvoiceNumber] END) AS [SalesOrders],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                         AND F.[CustomerKey] <> 0
                        THEN F.[CustomerKey] END) AS [KnownCustomers],
    SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
             THEN F.[Quantity] ELSE 0 END) AS [SoldQuantity],
    SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
             THEN F.[LineAmount] ELSE 0 END) AS [SalesAmount],
    COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Cancellation Return Candidate'
                        THEN F.[InvoiceNumber] END) AS [CancellationInvoices],
    -SUM(CASE WHEN TC.[TransactionCategory] = N'Cancellation Return Candidate'
              THEN F.[LineAmount] ELSE 0 END) AS [CancellationAmount],
    SUM(CASE WHEN TC.[TransactionCategory] IN
                  (N'Sales Candidate', N'Cancellation Return Candidate')
             THEN F.[LineAmount] ELSE 0 END) AS [NetSalesCandidate]
FROM [gold].[FactRetailTransaction] AS F
INNER JOIN [gold].[DimCountry] AS C
    ON F.[CountryKey] = C.[CountryKey]
INNER JOIN [gold].[DimProduct] AS P
    ON F.[ProductKey] = P.[ProductKey]
INNER JOIN [gold].[DimTransactionCategory] AS TC
    ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey]
WHERE P.[ProductRole] = N'Merchandise'
GROUP BY C.[CountryName];
GO

PRINT 'Executive, customer and country KPI views aligned to Merchandise role.';
GO
