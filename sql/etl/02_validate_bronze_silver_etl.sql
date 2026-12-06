/*
    Online Retail II - Bronze/Silver ETL validation
    Read-only queries. Run after installing the ETL procedure.
*/

USE [OnlineRetailDW];
GO

/* 1. Current layer row counts. */
SELECT
    (SELECT COUNT_BIG(*) FROM bronze.OnlineRetailRaw) AS BronzeRows,
    (SELECT COUNT_BIG(*) FROM silver.OnlineRetailClean) AS SilverRows;
GO

/* 2. Exact duplicate surplus currently present in Bronze. */
;WITH DuplicateGroups AS
(
    SELECT
        Invoice,
        StockCode,
        Description,
        Quantity,
        InvoiceDate,
        Price,
        [Customer ID],
        Country,
        COUNT_BIG(*) AS RowsInGroup
    FROM bronze.OnlineRetailRaw
    GROUP BY
        Invoice,
        StockCode,
        Description,
        Quantity,
        InvoiceDate,
        Price,
        [Customer ID],
        Country
    HAVING COUNT_BIG(*) > 1
)
SELECT
    COUNT_BIG(*) AS ExactDuplicateGroups,
    COALESCE(SUM(RowsInGroup), 0) AS RowsInsideDuplicateGroups,
    COALESCE(SUM(RowsInGroup - 1), 0) AS ExcessExactDuplicateRows
FROM DuplicateGroups;
GO

/* 3. Validate Silver derived LineAmount. */
SELECT
    COUNT_BIG(*) AS SilverRows,
    SUM(CASE
        WHEN LineAmount <> CONVERT(DECIMAL(19,4), Quantity * Price)
        THEN 1 ELSE 0
    END) AS LineAmountMismatches,
    SUM(CASE WHEN LineAmount IS NULL THEN 1 ELSE 0 END) AS NullLineAmountRows
FROM silver.OnlineRetailClean;
GO

/* 4. Silver transaction-category distribution. */
SELECT
    TransactionCategory,
    COUNT_BIG(*) AS Rows,
    SUM(CONVERT(BIGINT, Quantity)) AS NetQuantity,
    SUM(LineAmount) AS NetLineAmount
FROM silver.OnlineRetailClean
GROUP BY TransactionCategory
ORDER BY TransactionCategory;
GO

/* 5. Latest ETL audit history. */
SELECT TOP (20)
    RunID,
    ProcedureName,
    StartTimeUtc,
    EndTimeUtc,
    DurationMilliseconds,
    ApplyChanges,
    RunStatus,
    BronzeRows,
    CandidateRows,
    ExistingSilverRows,
    UnclassifiedRows,
    RowsToInsert,
    RowsToUpdate,
    RowsOnlyInSilver,
    RowsActuallyInserted,
    RowsActuallyUpdated,
    ErrorNumber,
    ErrorMessage
FROM audit.ETLRunLog
ORDER BY RunID DESC;
GO
