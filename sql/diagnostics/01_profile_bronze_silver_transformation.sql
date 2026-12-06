/*
    Online Retail II - Bronze to Silver Transformation Discovery
    READ-ONLY diagnostic. No INSERT, UPDATE, DELETE, TRUNCATE, or DDL.

    Run this against the existing OnlineRetailDW database.
    Purpose: discover exactly what the current Silver load changed or removed
    before writing a reproducible Bronze -> Silver ETL script.
*/
USE [OnlineRetailDW];
GO

/* Result set 1: row counts and source-row lineage reconciliation. */
;WITH Lineage AS
(
    SELECT
        B.[BronzeRowID],
        S.[SilverRowID],
        CASE WHEN EXISTS
        (
            SELECT
                B.[Invoice], B.[StockCode], B.[Description], B.[Quantity],
                B.[InvoiceDate], B.[Price], B.[Customer ID], B.[Country]
            EXCEPT
            SELECT
                S.[Invoice], S.[StockCode], S.[Description], S.[Quantity],
                S.[InvoiceDate], S.[Price], S.[Customer ID], S.[Country]
        ) THEN 1 ELSE 0 END AS [RawColumnsChanged],
        CASE
            WHEN CASE WHEN B.[Description] IS NULL
                       OR LTRIM(RTRIM(B.[Description])) = ''
                      THEN 1 ELSE 0 END <> CONVERT(INT, S.[DescriptionWasMissing])
            THEN 1 ELSE 0
        END AS [MissingDescriptionFlagMismatch]
    FROM [bronze].[OnlineRetailRaw] AS B
    LEFT JOIN [silver].[OnlineRetailClean] AS S
        ON S.[SourceSheet] = B.[SourceSheet]
       AND S.[SourceRowNumber] = B.[SourceRowNumber]
)
SELECT
    (SELECT COUNT_BIG(*) FROM [bronze].[OnlineRetailRaw]) AS [BronzeRows],
    (SELECT COUNT_BIG(*) FROM [silver].[OnlineRetailClean]) AS [SilverRows],
    (SELECT COUNT_BIG(*)
     FROM [bronze].[OnlineRetailRaw] AS B
     LEFT JOIN [silver].[OnlineRetailClean] AS S
       ON S.[SourceSheet] = B.[SourceSheet]
      AND S.[SourceRowNumber] = B.[SourceRowNumber]
     WHERE S.[SilverRowID] IS NULL) AS [BronzeRowsNotInSilver],
    (SELECT COUNT_BIG(*)
     FROM [silver].[OnlineRetailClean] AS S
     LEFT JOIN [bronze].[OnlineRetailRaw] AS B
       ON B.[SourceSheet] = S.[SourceSheet]
      AND B.[SourceRowNumber] = S.[SourceRowNumber]
     WHERE B.[BronzeRowID] IS NULL) AS [SilverRowsWithoutBronzeSource],
    (SELECT SUM(CONVERT(BIGINT, [RawColumnsChanged])) FROM Lineage)
        AS [MatchedRowsWithRawColumnChanges],
    (SELECT SUM(CONVERT(BIGINT, [MissingDescriptionFlagMismatch])) FROM Lineage)
        AS [MissingDescriptionFlagMismatches];
GO

/* Result set 2: exact duplicate groups in Bronze, excluding lineage columns.
   Excess rows = duplicates beyond the first row in each identical group. */
;WITH DuplicateGroups AS
(
    SELECT
        B.[Invoice],
        B.[StockCode],
        B.[Description],
        B.[Quantity],
        B.[InvoiceDate],
        B.[Price],
        B.[Customer ID],
        B.[Country],
        COUNT_BIG(*) AS [RowsInGroup]
    FROM [bronze].[OnlineRetailRaw] AS B
    GROUP BY
        B.[Invoice], B.[StockCode], B.[Description], B.[Quantity],
        B.[InvoiceDate], B.[Price], B.[Customer ID], B.[Country]
    HAVING COUNT_BIG(*) > 1
)
SELECT
    COUNT_BIG(*) AS [ExactDuplicateGroups],
    COALESCE(SUM([RowsInGroup]), 0) AS [RowsInsideDuplicateGroups],
    COALESCE(SUM([RowsInGroup] - 1), 0) AS [ExcessExactDuplicateRows]
FROM DuplicateGroups;
GO

/* Result set 3: missing description handling. */
SELECT
    N'Bronze NULL descriptions' AS [Metric],
    COUNT_BIG(*) AS [Rows]
FROM [bronze].[OnlineRetailRaw]
WHERE [Description] IS NULL

UNION ALL

SELECT
    N'Bronze blank descriptions',
    COUNT_BIG(*)
FROM [bronze].[OnlineRetailRaw]
WHERE [Description] IS NOT NULL
  AND LTRIM(RTRIM([Description])) = ''

UNION ALL

SELECT
    N'Silver DescriptionWasMissing = 1',
    COUNT_BIG(*)
FROM [silver].[OnlineRetailClean]
WHERE [DescriptionWasMissing] = 1;
GO

/* Result set 4: what replacement value was used for missing descriptions? */
SELECT
    [Description],
    COUNT_BIG(*) AS [Rows]
FROM [silver].[OnlineRetailClean]
WHERE [DescriptionWasMissing] = 1
GROUP BY [Description]
ORDER BY COUNT_BIG(*) DESC, [Description];
GO

/* Result set 5: transaction-category distribution and diagnostic indicators. */
SELECT
    [TransactionCategory],
    COUNT_BIG(*) AS [Rows],
    COUNT(DISTINCT [Invoice]) AS [DistinctInvoices],
    SUM(CONVERT(BIGINT, [Quantity])) AS [NetQuantity],
    SUM([LineAmount]) AS [NetLineAmount],
    SUM(CASE WHEN [Quantity] < 0 THEN 1 ELSE 0 END) AS [NegativeQuantityRows],
    SUM(CASE WHEN [Quantity] = 0 THEN 1 ELSE 0 END) AS [ZeroQuantityRows],
    SUM(CASE WHEN [Price] = 0 THEN 1 ELSE 0 END) AS [ZeroPriceRows],
    SUM(CASE WHEN [Invoice] LIKE 'C%' THEN 1 ELSE 0 END) AS [CInvoiceRows]
FROM [silver].[OnlineRetailClean]
GROUP BY [TransactionCategory]
ORDER BY [TransactionCategory];
GO

/* Result set 6: check the derived LineAmount on every Silver row. */
SELECT
    COUNT_BIG(*) AS [SilverRows],
    SUM(CASE
        WHEN [LineAmount] <> CONVERT(DECIMAL(19,4), [Quantity] * [Price])
        THEN 1 ELSE 0
    END) AS [LineAmountMismatches],
    SUM(CASE
        WHEN [LineAmount] IS NULL
        THEN 1 ELSE 0
    END) AS [NullLineAmountRows]
FROM [silver].[OnlineRetailClean];
GO

/* Result set 7: classification patterns by invoice, quantity and price. */
SELECT
    [TransactionCategory],
    CASE WHEN [Invoice] LIKE 'C%' THEN N'C-prefixed'
         ELSE N'Other invoice' END AS [InvoicePattern],
    CASE WHEN [Quantity] < 0 THEN N'Negative quantity'
         WHEN [Quantity] = 0 THEN N'Zero quantity'
         ELSE N'Positive quantity' END AS [QuantityPattern],
    CASE WHEN [Price] = 0 THEN N'Zero price'
         ELSE N'Non-zero price' END AS [PricePattern],
    COUNT_BIG(*) AS [Rows]
FROM [silver].[OnlineRetailClean]
GROUP BY
    [TransactionCategory],
    CASE WHEN [Invoice] LIKE 'C%' THEN N'C-prefixed'
         ELSE N'Other invoice' END,
    CASE WHEN [Quantity] < 0 THEN N'Negative quantity'
         WHEN [Quantity] = 0 THEN N'Zero quantity'
         ELSE N'Positive quantity' END,
    CASE WHEN [Price] = 0 THEN N'Zero price'
         ELSE N'Non-zero price' END
ORDER BY [TransactionCategory], [InvoicePattern], [QuantityPattern], [PricePattern];
GO

/* Result set 8: representative records for every category, up to 8 rows each. */
;WITH RankedExamples AS
(
    SELECT
        [TransactionCategory],
        [Invoice],
        [StockCode],
        [Description],
        [Quantity],
        [Price],
        [LineAmount],
        [DescriptionWasMissing],
        ROW_NUMBER() OVER
        (
            PARTITION BY [TransactionCategory]
            ORDER BY
                CASE WHEN [Quantity] < 0 THEN 0 ELSE 1 END,
                ABS(CONVERT(DECIMAL(19,4), [LineAmount])) DESC,
                [Invoice],
                [StockCode]
        ) AS [ExampleNumber]
    FROM [silver].[OnlineRetailClean]
)
SELECT
    [TransactionCategory],
    [Invoice],
    [StockCode],
    [Description],
    [Quantity],
    [Price],
    [LineAmount],
    [DescriptionWasMissing]
FROM RankedExamples
WHERE [ExampleNumber] <= 8
ORDER BY [TransactionCategory], [ExampleNumber];
GO
