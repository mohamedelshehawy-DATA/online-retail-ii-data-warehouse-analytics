/*
    Validation for 01_align_merchandise_sales_and_fix_mom.sql
    Read-only: this script does not modify warehouse data.
*/
USE [OnlineRetailDW];
GO

/* 1. Compare the monthly view total to the direct DAX-equivalent filter. */
WITH DirectMerchandise AS
(
    SELECT
        SUM(F.[LineAmount]) AS [DirectGrossMerchandiseSales],
        COUNT(DISTINCT F.[InvoiceNumber]) AS [DirectSalesOrders],
        SUM(CONVERT(BIGINT, F.[Quantity])) AS [DirectUnitsSold],
        COUNT(DISTINCT CASE
            WHEN F.[CustomerKey] <> 0 THEN F.[CustomerKey]
        END) AS [DirectKnownCustomers]
    FROM [gold].[FactRetailTransaction] AS F
    INNER JOIN [gold].[DimProduct] AS P
        ON F.[ProductKey] = P.[ProductKey]
    INNER JOIN [gold].[DimTransactionCategory] AS TC
        ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey]
    WHERE TC.[TransactionCategory] = N'Sales Candidate'
      AND P.[ProductRole] = N'Merchandise'
),
MonthlyView AS
(
    SELECT
        SUM([SalesAmount]) AS [MonthlyGrossMerchandiseSales],
        SUM([UnitsSold]) AS [MonthlyUnitsSold]
    FROM [gold].[vw_MonthlySales]
)
SELECT
    D.[DirectGrossMerchandiseSales],
    M.[MonthlyGrossMerchandiseSales],
    D.[DirectGrossMerchandiseSales] - M.[MonthlyGrossMerchandiseSales]
        AS [SalesAmountDifference],
    D.[DirectSalesOrders],
    D.[DirectUnitsSold],
    M.[MonthlyUnitsSold]
FROM DirectMerchandise AS D
CROSS JOIN MonthlyView AS M;
GO

/* 2. Confirm that every month in the covered source span is represented. */
WITH MonthStats AS
(
    SELECT
        MIN([MonthStart]) AS [FirstMonth],
        MAX([MonthStart]) AS [LastMonth],
        COUNT_BIG(*) AS [ActualMonthRows]
    FROM [gold].[vw_MonthlySalesGrowth]
)
SELECT
    [FirstMonth],
    [LastMonth],
    [ActualMonthRows],
    DATEDIFF(MONTH, [FirstMonth], [LastMonth]) + 1 AS [ExpectedMonthRows],
    [ActualMonthRows] -
        (DATEDIFF(MONTH, [FirstMonth], [LastMonth]) + 1) AS [MissingMonthRows]
FROM MonthStats;
GO

/* 3. This result set should return zero rows. */
SELECT
    [CalendarYear],
    [MonthNumber],
    [MonthName],
    [IsWithinSourceDateRange],
    [PreviousMonthCoverage],
    [SalesAmount],
    [PreviousMonthSales],
    [MoMGrowthPercent]
FROM [gold].[vw_MonthlySalesGrowth]
WHERE [MoMGrowthPercent] IS NOT NULL
  AND NOT (
      [IsWithinSourceDateRange] = 1
      AND [PreviousMonthCoverage] = 1
      AND [PreviousMonthSales] <> 0
  );
GO

/* 4. Inspect zero-sales months, which are retained in the month spine. */
SELECT
    [CalendarYear],
    [MonthNumber],
    [MonthName],
    [TotalOrders],
    [UnitsSold],
    [SalesAmount],
    [MoMGrowthPercent]
FROM [gold].[vw_MonthlySalesGrowth]
WHERE [TotalOrders] = 0
   OR [SalesAmount] = 0
ORDER BY [CalendarYear], [MonthNumber];
GO
