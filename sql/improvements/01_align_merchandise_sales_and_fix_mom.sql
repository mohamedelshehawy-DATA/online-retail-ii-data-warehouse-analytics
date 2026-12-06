/*
    Online Retail II - SQL Analytics Alignment
    Purpose:
      1) Align vw_MonthlySales with Power BI [Gross Merchandise Sales]
         by filtering ProductRole = 'Merchandise'.
      2) Build a complete month spine before applying LAG so a month with no
         sales cannot cause the prior available month to be mistaken for the
         immediately previous calendar month.

    Preconditions:
      - Database: OnlineRetailDW
      - Gold FactRetailTransaction, DimDate, DimProduct,
        DimTransactionCategory already exist and are populated.
      - DimDate contains one row for every date in the source range.

    Safe deployment:
      - CREATE OR ALTER VIEW replaces only the two named views.
      - No warehouse table rows are inserted, updated, or deleted.
*/
USE [OnlineRetailDW];
GO

/* 1. Monthly merchandise sales: same filter as the Power BI measures. */
CREATE OR ALTER VIEW [gold].[vw_MonthlySales]
AS
SELECT
    D.[CalendarYear],
    D.[MonthNumber],
    D.[MonthName],
    COUNT(DISTINCT F.[InvoiceNumber]) AS [TotalOrders],
    COUNT(DISTINCT CASE
        WHEN F.[CustomerKey] <> 0 THEN F.[CustomerKey]
    END) AS [KnownCustomers],
    SUM(F.[Quantity]) AS [UnitsSold],
    SUM(F.[LineAmount]) AS [SalesAmount],
    CAST(
        SUM(F.[LineAmount]) /
        NULLIF(COUNT(DISTINCT F.[InvoiceNumber]), 0)
        AS DECIMAL(19,2)
    ) AS [AverageOrderValue]
FROM [gold].[FactRetailTransaction] AS F
INNER JOIN [gold].[DimDate] AS D
    ON F.[DateKey] = D.[DateKey]
INNER JOIN [gold].[DimProduct] AS P
    ON F.[ProductKey] = P.[ProductKey]
INNER JOIN [gold].[DimTransactionCategory] AS TC
    ON F.[TransactionCategoryKey] = TC.[TransactionCategoryKey]
WHERE
    TC.[TransactionCategory] = N'Sales Candidate'
    AND P.[ProductRole] = N'Merchandise'
GROUP BY
    D.[CalendarYear],
    D.[MonthNumber],
    D.[MonthName];
GO

/* 2. Month-over-month growth with a complete month spine. */
CREATE OR ALTER VIEW [gold].[vw_MonthlySalesGrowth]
AS
WITH SourceBounds AS
(
    SELECT
        MIN(D.[FullDate]) AS [SourceStartDate],
        MAX(D.[FullDate]) AS [SourceEndDate]
    FROM [gold].[FactRetailTransaction] AS F
    INNER JOIN [gold].[DimDate] AS D
        ON F.[DateKey] = D.[DateKey]
),
CalendarMonths AS
(
    SELECT
        DATEFROMPARTS(D.[CalendarYear], D.[MonthNumber], 1) AS [MonthStart],
        MAX(D.[MonthName]) AS [MonthName]
    FROM [gold].[DimDate] AS D
    WHERE D.[FullDate] IS NOT NULL
    GROUP BY D.[CalendarYear], D.[MonthNumber]
),
MonthSpine AS
(
    SELECT
        CM.[MonthStart],
        CM.[MonthName],
        EOMONTH(CM.[MonthStart]) AS [MonthEnd],
        B.[SourceStartDate],
        B.[SourceEndDate]
    FROM CalendarMonths AS CM
    CROSS JOIN SourceBounds AS B
    WHERE EOMONTH(CM.[MonthStart]) >= B.[SourceStartDate]
      AND CM.[MonthStart] <= DATEFROMPARTS(
          YEAR(B.[SourceEndDate]), MONTH(B.[SourceEndDate]), 1
      )
),
MonthlyBase AS
(
    SELECT
        YEAR(MS.[MonthStart]) AS [CalendarYear],
        MONTH(MS.[MonthStart]) AS [MonthNumber],
        MS.[MonthName],
        COALESCE(M.[TotalOrders], 0) AS [TotalOrders],
        COALESCE(M.[KnownCustomers], 0) AS [KnownCustomers],
        COALESCE(M.[UnitsSold], CONVERT(BIGINT, 0)) AS [UnitsSold],
        COALESCE(M.[SalesAmount], CONVERT(DECIMAL(38,4), 0)) AS [SalesAmount],
        M.[AverageOrderValue] AS [AverageOrderValue],
        MS.[MonthStart],
        MS.[MonthEnd],
        CASE
            WHEN MS.[MonthStart] >= MS.[SourceStartDate]
             AND MS.[MonthEnd] <= MS.[SourceEndDate]
            THEN 1 ELSE 0
        END AS [IsWithinSourceDateRange]
    FROM MonthSpine AS MS
    LEFT JOIN [gold].[vw_MonthlySales] AS M
        ON M.[CalendarYear] = YEAR(MS.[MonthStart])
       AND M.[MonthNumber] = MONTH(MS.[MonthStart])
),
Lagged AS
(
    SELECT
        MB.*,
        LAG(MB.[SalesAmount]) OVER (ORDER BY MB.[MonthStart])
            AS [PreviousMonthSales],
        LAG(MB.[IsWithinSourceDateRange]) OVER (ORDER BY MB.[MonthStart])
            AS [PreviousMonthCoverage]
    FROM MonthlyBase AS MB
)
SELECT
    [CalendarYear],
    [MonthNumber],
    [MonthName],
    [TotalOrders],
    [KnownCustomers],
    [UnitsSold],
    [SalesAmount],
    [AverageOrderValue],
    [MonthStart],
    [MonthEnd],
    [IsWithinSourceDateRange],
    [PreviousMonthSales],
    [PreviousMonthCoverage],
    CASE
        WHEN [IsWithinSourceDateRange] = 1
         AND [PreviousMonthCoverage] = 1
        THEN CAST(
            100.0 * ([SalesAmount] - [PreviousMonthSales]) /
            NULLIF([PreviousMonthSales], 0)
            AS DECIMAL(10,2)
        )
        ELSE NULL
    END AS [MoMGrowthPercent]
FROM Lagged;
GO

PRINT 'Monthly merchandise sales and MoM growth views were updated.';
GO
