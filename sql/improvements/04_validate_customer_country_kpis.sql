/*
    Read-only validation for 03_align_customer_country_kpis.sql
*/
USE [OnlineRetailDW];
GO

/* 1. Direct DAX-equivalent aggregate compared with the executive view. */
WITH Direct AS
(
    SELECT
        SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                  AND P.[ProductRole] = N'Merchandise'
                 THEN F.[LineAmount] ELSE 0 END) AS [SalesAmount],
        COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                             AND P.[ProductRole] = N'Merchandise'
                            THEN F.[InvoiceNumber] END) AS [SalesOrders],
        COUNT(DISTINCT CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                             AND P.[ProductRole] = N'Merchandise'
                             AND F.[CustomerKey] <> 0
                            THEN F.[CustomerKey] END) AS [KnownCustomers],
        SUM(CASE WHEN TC.[TransactionCategory] = N'Sales Candidate'
                  AND P.[ProductRole] = N'Merchandise'
                 THEN F.[Quantity] ELSE 0 END) AS [UnitsSold],
        -SUM(CASE WHEN TC.[TransactionCategory] = N'Cancellation Return Candidate'
                  AND P.[ProductRole] = N'Merchandise'
                  THEN F.[LineAmount] ELSE 0 END) AS [CancellationAmount]
    FROM [gold].[FactRetailTransaction] AS F
    INNER JOIN [gold].[DimProduct] AS P
        ON F.[ProductKey] = P.[ProductKey]
    INNER JOIN [gold].[DimTransactionCategory] AS TC
        ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey]
)
SELECT
    D.[SalesAmount] AS [DirectSalesAmount],
    V.[SalesAmountCandidate] AS [ViewSalesAmount],
    D.[SalesAmount] - V.[SalesAmountCandidate] AS [SalesAmountDifference],
    D.[SalesOrders] AS [DirectSalesOrders],
    V.[SalesOrders] AS [ViewSalesOrders],
    D.[KnownCustomers] AS [DirectKnownCustomers],
    V.[KnownSalesCustomers] AS [ViewKnownCustomers],
    D.[UnitsSold] AS [DirectUnitsSold],
    V.[SoldQuantity] AS [ViewUnitsSold],
    D.[CancellationAmount] AS [DirectCancellationAmount],
    V.[CancellationAmountCandidate] AS [ViewCancellationAmount]
FROM Direct AS D
CROSS JOIN [gold].[vw_RetailKPI_Summary] AS V;
GO

/* 2. Customer view: both EXCEPT directions should return zero rows. */
WITH Direct AS
(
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
    INNER JOIN [gold].[DimCustomer] AS C ON F.[CustomerKey] = C.[CustomerKey]
    INNER JOIN [gold].[DimProduct] AS P ON F.[ProductKey] = P.[ProductKey]
    INNER JOIN [gold].[DimTransactionCategory] AS TC
        ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey]
    WHERE F.[CustomerKey] <> 0
      AND P.[ProductRole] = N'Merchandise'
    GROUP BY C.[CustomerID]
),
OnlyInDirect AS
(
    SELECT * FROM Direct
    EXCEPT
    SELECT * FROM [gold].[vw_CustomerPerformance]
),
OnlyInView AS
(
    SELECT * FROM [gold].[vw_CustomerPerformance]
    EXCEPT
    SELECT * FROM Direct
)
SELECT
    (SELECT COUNT_BIG(*) FROM OnlyInDirect) AS [CustomerRowsOnlyInDirect],
    (SELECT COUNT_BIG(*) FROM OnlyInView) AS [CustomerRowsOnlyInView];
GO

/* 3. Country view: both EXCEPT directions should return zero rows. */
WITH Direct AS
(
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
    INNER JOIN [gold].[DimCountry] AS C ON F.[CountryKey] = C.[CountryKey]
    INNER JOIN [gold].[DimProduct] AS P ON F.[ProductKey] = P.[ProductKey]
    INNER JOIN [gold].[DimTransactionCategory] AS TC
        ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey]
    WHERE P.[ProductRole] = N'Merchandise'
    GROUP BY C.[CountryName]
),
OnlyInDirect AS
(
    SELECT * FROM Direct
    EXCEPT
    SELECT * FROM [gold].[vw_CountryPerformance]
),
OnlyInView AS
(
    SELECT * FROM [gold].[vw_CountryPerformance]
    EXCEPT
    SELECT * FROM Direct
)
SELECT
    (SELECT COUNT_BIG(*) FROM OnlyInDirect) AS [CountryRowsOnlyInDirect],
    (SELECT COUNT_BIG(*) FROM OnlyInView) AS [CountryRowsOnlyInView];
GO
