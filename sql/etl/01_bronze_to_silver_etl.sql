/*
    Online Retail II - Bronze to Silver ETL
    Target database: OnlineRetailDW
    SQL Server / T-SQL

    Prerequisites:
      - bronze.OnlineRetailRaw already populated.
      - silver.OnlineRetailClean exists with the project schema.
      - SourceSheet + SourceRowNumber uniquely identify source records.

    Behavior:
      - Deduplicates on all eight original source columns.
      - Keeps the lowest BronzeRowID in each exact-duplicate group.
      - Replaces NULL/blank descriptions with 'Unknown' and sets a flag.
      - Applies the six validated transaction categories.
      - Derives LineAmount = Quantity * Price.
      - Supports dry-run (@ApplyChanges = 0) and apply (@ApplyChanges = 1).
      - Inserts new source keys and updates changed existing source keys.
      - Does not delete Silver rows missing from the current Bronze candidate.
      - Logs successful and failed runs in audit.ETLRunLog.

    Validation evidence:
      - Full development database dry-run: 1,033,036 candidate rows;
        1,033,036 existing Silver rows; zero missing/mismatched rows.
      - Isolated synthetic test database: initial load, insert, update,
        idempotent rerun, failure logging, and recovery were exercised.
*/

USE [OnlineRetailDW];
GO

/* ---------------------------------------------------------
   0. Preflight
   --------------------------------------------------------- */

IF OBJECT_ID(N'bronze.OnlineRetailRaw', N'U') IS NULL
    THROW 51030, 'Required table bronze.OnlineRetailRaw was not found.', 1;
GO

IF OBJECT_ID(N'silver.OnlineRetailClean', N'U') IS NULL
    THROW 51031, 'Required table silver.OnlineRetailClean was not found.', 1;
GO

IF SCHEMA_ID(N'audit') IS NULL
    EXEC(N'CREATE SCHEMA audit AUTHORIZATION dbo;');
GO

/* ---------------------------------------------------------
   1. Audit table
   --------------------------------------------------------- */

IF OBJECT_ID(N'audit.ETLRunLog', N'U') IS NULL
BEGIN
    CREATE TABLE audit.ETLRunLog
    (
        RunID BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_ETLRunLog PRIMARY KEY,

        ProcedureName SYSNAME NOT NULL,
        StartTimeUtc DATETIME2(3) NOT NULL,
        EndTimeUtc DATETIME2(3) NULL,
        DurationMilliseconds BIGINT NULL,

        ApplyChanges BIT NOT NULL,

        RunStatus VARCHAR(20) NOT NULL,

        BronzeRows BIGINT NULL,
        CandidateRows BIGINT NULL,
        ExistingSilverRows BIGINT NULL,
        UnclassifiedRows BIGINT NULL,

        RowsToInsert BIGINT NULL,
        RowsToUpdate BIGINT NULL,
        RowsOnlyInSilver BIGINT NULL,

        RowsActuallyInserted BIGINT NULL,
        RowsActuallyUpdated BIGINT NULL,

        ErrorNumber INT NULL,
        ErrorSeverity INT NULL,
        ErrorState INT NULL,
        ErrorProcedure NVARCHAR(128) NULL,
        ErrorLine INT NULL,
        ErrorMessage NVARCHAR(4000) NULL,

        CONSTRAINT CK_ETLRunLog_Status
            CHECK (RunStatus IN ('Running', 'Succeeded', 'Failed'))
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'audit.ETLRunLog')
      AND name = N'IX_ETLRunLog_StartTime'
)
BEGIN
    CREATE INDEX IX_ETLRunLog_StartTime
        ON audit.ETLRunLog(StartTimeUtc DESC);
END;
GO

/* ---------------------------------------------------------
   2. Bronze-to-Silver ETL procedure
   --------------------------------------------------------- */

CREATE OR ALTER PROCEDURE silver.usp_LoadOnlineRetailClean
    @ApplyChanges BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    /* Reject invalid invocation before creating a run record. */
    IF @ApplyChanges IS NULL
        THROW 51004,
            'Invalid parameter: @ApplyChanges must be 0 (dry-run) or 1 (apply). No audit row was created.',
            1;

    /* Avoid ambiguous ownership of the transaction. */
    IF @@TRANCOUNT > 0
        THROW 51020,
            'Run this procedure outside an existing transaction.',
            1;

    DECLARE
        @RunID BIGINT,
        @StartTimeUtc DATETIME2(3),
        @EndTimeUtc DATETIME2(3),

        @BronzeRows BIGINT = NULL,
        @CandidateRows BIGINT = NULL,
        @ExistingRows BIGINT = NULL,
        @UnclassifiedRows BIGINT = NULL,

        @RowsToInsert BIGINT = NULL,
        @RowsToUpdate BIGINT = NULL,
        @RowsOnlyInSilver BIGINT = NULL,

        @RowsInserted BIGINT = 0,
        @RowsUpdated BIGINT = 0,

        @ErrorNumber INT,
        @ErrorSeverity INT,
        @ErrorState INT,
        @ErrorProcedure NVARCHAR(128),
        @ErrorLine INT,
        @ErrorMessage NVARCHAR(4000);

    SET @StartTimeUtc = SYSUTCDATETIME();

    /* Create the Running log row outside the ETL transaction.
       This allows the failure record to survive an ETL rollback. */
    INSERT INTO audit.ETLRunLog
    (
        ProcedureName,
        StartTimeUtc,
        ApplyChanges,
        RunStatus
    )
    VALUES
    (
        N'silver.usp_LoadOnlineRetailClean',
        @StartTimeUtc,
        @ApplyChanges,
        'Running'
    );

    SET @RunID = CONVERT(BIGINT, SCOPE_IDENTITY());

    BEGIN TRY

        BEGIN TRANSACTION;

        /* -------------------------------------------------
           2.1 Build the Silver candidate
           ------------------------------------------------- */

        ;WITH RankedBronze AS
        (
            SELECT
                B.*,

                ROW_NUMBER() OVER
                (
                    PARTITION BY
                        B.Invoice,
                        B.StockCode,
                        B.Description,
                        B.Quantity,
                        B.InvoiceDate,
                        B.Price,
                        B.[Customer ID],
                        B.Country
                    ORDER BY B.BronzeRowID ASC
                ) AS DuplicateRank

            FROM bronze.OnlineRetailRaw AS B WITH (HOLDLOCK)
        ),

        TransformedData AS
        (
            SELECT
                SourceSheet,
                SourceRowNumber,

                Invoice,
                StockCode,

                CASE
                    WHEN Description IS NULL
                      OR LTRIM(RTRIM(Description)) = ''
                    THEN N'Unknown'
                    ELSE Description
                END AS Description,

                Quantity,
                InvoiceDate,
                Price,
                [Customer ID],
                Country,

                CAST
                (
                    CASE
                        WHEN Description IS NULL
                          OR LTRIM(RTRIM(Description)) = ''
                        THEN 1
                        ELSE 0
                    END AS BIT
                ) AS DescriptionWasMissing,

                CAST
                (
                    CASE
                        WHEN LEFT(Invoice, 1) = 'A'
                         AND StockCode = 'B'
                         AND Description = N'Adjust bad debt'
                         AND Quantity > 0
                         AND Price <> 0
                            THEN N'Accounting Adjustment'

                        WHEN LEFT(Invoice, 1) = 'C'
                         AND Quantity < 0
                         AND Price <> 0
                            THEN N'Cancellation Return Candidate'

                        WHEN LEFT(Invoice, 1) = 'C'
                         AND Quantity > 0
                         AND Price <> 0
                            THEN N'C Invoice Exception'

                        WHEN LEFT(Invoice, 1) <> 'C'
                         AND Quantity < 0
                         AND Price = 0
                            THEN N'Operational Adjustment Candidate'

                        WHEN LEFT(Invoice, 1) <> 'C'
                         AND Quantity > 0
                         AND Price = 0
                            THEN N'Zero Price Transaction'

                        WHEN LEFT(Invoice, 1) <> 'C'
                         AND Quantity > 0
                         AND Price <> 0
                            THEN N'Sales Candidate'

                        ELSE N'UNCLASSIFIED'
                    END AS NVARCHAR(100)
                ) AS TransactionCategory,

                CONVERT
                (
                    DECIMAL(19,4),
                    Quantity * Price
                ) AS LineAmount

            FROM RankedBronze
            WHERE DuplicateRank = 1
        )

        SELECT *
        INTO #SilverCandidate
        FROM TransformedData;


        /* -------------------------------------------------
           2.2 Collect counts and enforce data-quality gates
           ------------------------------------------------- */

        SELECT @BronzeRows = COUNT_BIG(*)
        FROM bronze.OnlineRetailRaw;

        SELECT @CandidateRows = COUNT_BIG(*)
        FROM #SilverCandidate;

        SELECT @ExistingRows = COUNT_BIG(*)
        FROM silver.OnlineRetailClean;

        SELECT @UnclassifiedRows = COUNT_BIG(*)
        FROM #SilverCandidate
        WHERE TransactionCategory = N'UNCLASSIFIED';

        IF @CandidateRows = 0
            THROW 51001,
                'ETL stopped: candidate dataset is empty.',
                1;

        IF @UnclassifiedRows > 0
            THROW 51002,
                'ETL stopped: unclassified transactions detected.',
                1;

        IF EXISTS
        (
            SELECT SourceSheet, SourceRowNumber
            FROM #SilverCandidate
            GROUP BY SourceSheet, SourceRowNumber
            HAVING COUNT_BIG(*) > 1
        )
            THROW 51003,
                'ETL stopped: duplicate source keys detected.',
                1;


        /* -------------------------------------------------
           2.3 Compare candidate to current Silver
           ------------------------------------------------- */

        ;WITH Comparison AS
        (
            SELECT
                CASE WHEN C.SourceSheet IS NOT NULL
                     THEN 1 ELSE 0 END AS CandidateExists,

                CASE WHEN S.SourceSheet IS NOT NULL
                     THEN 1 ELSE 0 END AS SilverExists,

                CASE
                    WHEN C.SourceSheet IS NOT NULL
                     AND S.SourceSheet IS NOT NULL
                     AND EXISTS
                     (
                         SELECT
                             C.Invoice,
                             C.StockCode,
                             C.Description,
                             C.Quantity,
                             C.InvoiceDate,
                             C.Price,
                             C.[Customer ID],
                             C.Country,
                             C.DescriptionWasMissing,
                             C.TransactionCategory,
                             C.LineAmount
                         EXCEPT
                         SELECT
                             S.Invoice,
                             S.StockCode,
                             S.Description,
                             S.Quantity,
                             S.InvoiceDate,
                             S.Price,
                             S.[Customer ID],
                             S.Country,
                             S.DescriptionWasMissing,
                             S.TransactionCategory,
                             S.LineAmount
                     )
                    THEN 1 ELSE 0
                END AS ValuesMismatch

            FROM #SilverCandidate AS C

            FULL OUTER JOIN silver.OnlineRetailClean AS S
                ON S.SourceSheet = C.SourceSheet
               AND S.SourceRowNumber = C.SourceRowNumber
        )

        SELECT
            @RowsToInsert =
                COALESCE
                (
                    SUM(CASE
                        WHEN CandidateExists = 1
                         AND SilverExists = 0
                        THEN 1 ELSE 0
                    END), 0
                ),

            @RowsToUpdate =
                COALESCE(SUM(ValuesMismatch), 0),

            @RowsOnlyInSilver =
                COALESCE
                (
                    SUM(CASE
                        WHEN CandidateExists = 0
                         AND SilverExists = 1
                        THEN 1 ELSE 0
                    END), 0
                )

        FROM Comparison;


        /* -------------------------------------------------
           2.4 Apply changes only when requested
           ------------------------------------------------- */

        IF @ApplyChanges = 1
        BEGIN

            /* Update changed source records; preserve SilverRowID. */

            UPDATE S
            SET
                S.Invoice = C.Invoice,
                S.StockCode = C.StockCode,
                S.Description = C.Description,
                S.Quantity = C.Quantity,
                S.InvoiceDate = C.InvoiceDate,
                S.Price = C.Price,
                S.[Customer ID] = C.[Customer ID],
                S.Country = C.Country,
                S.DescriptionWasMissing = C.DescriptionWasMissing,
                S.TransactionCategory = C.TransactionCategory,
                S.LineAmount = C.LineAmount

            FROM silver.OnlineRetailClean AS S
                WITH (UPDLOCK, HOLDLOCK)

            INNER JOIN #SilverCandidate AS C
                ON C.SourceSheet = S.SourceSheet
               AND C.SourceRowNumber = S.SourceRowNumber

            WHERE EXISTS
            (
                SELECT
                    S.Invoice,
                    S.StockCode,
                    S.Description,
                    S.Quantity,
                    S.InvoiceDate,
                    S.Price,
                    S.[Customer ID],
                    S.Country,
                    S.DescriptionWasMissing,
                    S.TransactionCategory,
                    S.LineAmount
                EXCEPT
                SELECT
                    C.Invoice,
                    C.StockCode,
                    C.Description,
                    C.Quantity,
                    C.InvoiceDate,
                    C.Price,
                    C.[Customer ID],
                    C.Country,
                    C.DescriptionWasMissing,
                    C.TransactionCategory,
                    C.LineAmount
            );

            SET @RowsUpdated = @@ROWCOUNT;


            /* Insert source keys not yet present in Silver. */

            INSERT INTO silver.OnlineRetailClean
            (
                SourceSheet,
                SourceRowNumber,
                Invoice,
                StockCode,
                Description,
                Quantity,
                InvoiceDate,
                Price,
                [Customer ID],
                Country,
                DescriptionWasMissing,
                TransactionCategory,
                LineAmount
            )
            SELECT
                C.SourceSheet,
                C.SourceRowNumber,
                C.Invoice,
                C.StockCode,
                C.Description,
                C.Quantity,
                C.InvoiceDate,
                C.Price,
                C.[Customer ID],
                C.Country,
                C.DescriptionWasMissing,
                C.TransactionCategory,
                C.LineAmount

            FROM #SilverCandidate AS C

            WHERE NOT EXISTS
            (
                SELECT 1
                FROM silver.OnlineRetailClean AS S
                    WITH (UPDLOCK, HOLDLOCK)
                WHERE S.SourceSheet = C.SourceSheet
                  AND S.SourceRowNumber = C.SourceRowNumber
            );

            SET @RowsInserted = @@ROWCOUNT;

        END;


        /* -------------------------------------------------
           2.5 Write success status inside the ETL transaction
           ------------------------------------------------- */

        SET @EndTimeUtc = SYSUTCDATETIME();

        UPDATE audit.ETLRunLog
        SET
            EndTimeUtc = @EndTimeUtc,
            DurationMilliseconds =
                DATEDIFF_BIG(MILLISECOND, @StartTimeUtc, @EndTimeUtc),

            RunStatus = 'Succeeded',

            BronzeRows = @BronzeRows,
            CandidateRows = @CandidateRows,
            ExistingSilverRows = @ExistingRows,
            UnclassifiedRows = @UnclassifiedRows,

            RowsToInsert = @RowsToInsert,
            RowsToUpdate = @RowsToUpdate,
            RowsOnlyInSilver = @RowsOnlyInSilver,

            RowsActuallyInserted = @RowsInserted,
            RowsActuallyUpdated = @RowsUpdated

        WHERE RunID = @RunID;

        IF @@ROWCOUNT <> 1
            THROW 51005,
                'ETL stopped: the success audit record could not be updated.',
                1;

        COMMIT TRANSACTION;

    END TRY

    BEGIN CATCH

        /* Undo Silver changes if the ETL transaction failed. */

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        /* Rolled-back DML must not be reported as completed. */
        SET @RowsInserted = 0;
        SET @RowsUpdated = 0;

        SET @ErrorNumber = ERROR_NUMBER();
        SET @ErrorSeverity = ERROR_SEVERITY();
        SET @ErrorState = ERROR_STATE();
        SET @ErrorProcedure = ERROR_PROCEDURE();
        SET @ErrorLine = ERROR_LINE();
        SET @ErrorMessage = ERROR_MESSAGE();

        SET @EndTimeUtc = SYSUTCDATETIME();

        /* This update is outside the rolled-back ETL transaction. */
        UPDATE audit.ETLRunLog
        SET
            EndTimeUtc = @EndTimeUtc,
            DurationMilliseconds =
                DATEDIFF_BIG(MILLISECOND, @StartTimeUtc, @EndTimeUtc),

            RunStatus = 'Failed',

            BronzeRows = @BronzeRows,
            CandidateRows = @CandidateRows,
            ExistingSilverRows = @ExistingRows,
            UnclassifiedRows = @UnclassifiedRows,

            RowsToInsert = @RowsToInsert,
            RowsToUpdate = @RowsToUpdate,
            RowsOnlyInSilver = @RowsOnlyInSilver,

            RowsActuallyInserted = @RowsInserted,
            RowsActuallyUpdated = @RowsUpdated,

            ErrorNumber = @ErrorNumber,
            ErrorSeverity = @ErrorSeverity,
            ErrorState = @ErrorState,
            ErrorProcedure = @ErrorProcedure,
            ErrorLine = @ErrorLine,
            ErrorMessage = @ErrorMessage

        WHERE RunID = @RunID;

        IF OBJECT_ID(N'tempdb..#SilverCandidate') IS NOT NULL
            DROP TABLE #SilverCandidate;

        THROW;

    END CATCH;


    /* -----------------------------------------------------
       3. Return execution summary after successful commit
       ----------------------------------------------------- */

    SELECT
        @RunID AS RunID,
        @ApplyChanges AS ApplyChanges,

        @BronzeRows AS BronzeRows,
        @CandidateRows AS CandidateRows,
        @ExistingRows AS ExistingSilverRows,

        @UnclassifiedRows AS UnclassifiedRows,

        @RowsToInsert AS RowsToInsert,
        @RowsToUpdate AS RowsToUpdate,
        @RowsOnlyInSilver AS RowsOnlyInSilver,

        @RowsInserted AS RowsActuallyInserted,
        @RowsUpdated AS RowsActuallyUpdated;


    SELECT
        TransactionCategory,
        COUNT_BIG(*) AS Rows,
        SUM(CONVERT(BIGINT, Quantity)) AS NetQuantity,
        SUM(LineAmount) AS NetLineAmount
    FROM #SilverCandidate
    GROUP BY TransactionCategory
    ORDER BY TransactionCategory;

    DROP TABLE #SilverCandidate;

END;
GO

/* Default invocation is a read-only dry run. */
-- EXEC silver.usp_LoadOnlineRetailClean @ApplyChanges = 0;

-- Apply changes only after reviewing the dry-run output:
-- EXEC silver.usp_LoadOnlineRetailClean @ApplyChanges = 1;
