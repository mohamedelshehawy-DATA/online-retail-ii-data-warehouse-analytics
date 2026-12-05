/*
  Online Retail II — Gold warehouse validation checks
  Run in the OnlineRetailDW database after the Gold layer has been loaded.
  These are read-only checks; they do not modify warehouse data.
*/

-- 1. Row counts for the fact and dimensions.
SELECT 'gold.FactRetailTransaction' AS table_name, COUNT_BIG(*) AS row_count
FROM gold.FactRetailTransaction
UNION ALL SELECT 'gold.DimProduct', COUNT_BIG(*) FROM gold.DimProduct
UNION ALL SELECT 'gold.DimCustomer', COUNT_BIG(*) FROM gold.DimCustomer
UNION ALL SELECT 'gold.DimDate', COUNT_BIG(*) FROM gold.DimDate
UNION ALL SELECT 'gold.DimCountry', COUNT_BIG(*) FROM gold.DimCountry
UNION ALL SELECT 'gold.DimTransactionCategory', COUNT_BIG(*) FROM gold.DimTransactionCategory;
GO

-- 2. Fact rows with unresolved dimension keys.
SELECT
    SUM(CASE WHEN p.ProductKey IS NULL THEN 1 ELSE 0 END) AS missing_product_key,
    SUM(CASE WHEN c.CustomerKey IS NULL THEN 1 ELSE 0 END) AS missing_customer_key,
    SUM(CASE WHEN d.DateKey IS NULL THEN 1 ELSE 0 END) AS missing_date_key,
    SUM(CASE WHEN co.CountryKey IS NULL THEN 1 ELSE 0 END) AS missing_country_key,
    SUM(CASE WHEN tc.TransactionCategoryKey IS NULL THEN 1 ELSE 0 END) AS missing_transaction_category_key
FROM gold.FactRetailTransaction AS f
LEFT JOIN gold.DimProduct AS p ON f.ProductKey = p.ProductKey
LEFT JOIN gold.DimCustomer AS c ON f.CustomerKey = c.CustomerKey
LEFT JOIN gold.DimDate AS d ON f.DateKey = d.DateKey
LEFT JOIN gold.DimCountry AS co ON f.CountryKey = co.CountryKey
LEFT JOIN gold.DimTransactionCategory AS tc ON f.TransactionCategoryKey = tc.TransactionCategoryKey;
GO

-- 3. Transaction category distribution.
SELECT
    tc.TransactionCategory,
    COUNT_BIG(*) AS transaction_lines,
    SUM(f.Quantity) AS total_quantity,
    SUM(f.LineAmount) AS total_line_amount
FROM gold.FactRetailTransaction AS f
INNER JOIN gold.DimTransactionCategory AS tc
    ON f.TransactionCategoryKey = tc.TransactionCategoryKey
GROUP BY tc.TransactionCategory
ORDER BY transaction_lines DESC;
GO

-- 4. Date coverage in the fact table (excluding the Unknown date member).
SELECT
    MIN(d.FullDate) AS first_transaction_date,
    MAX(d.FullDate) AS last_transaction_date,
    COUNT(DISTINCT f.DateKey) AS distinct_date_keys
FROM gold.FactRetailTransaction AS f
INNER JOIN gold.DimDate AS d ON f.DateKey = d.DateKey
WHERE d.FullDate IS NOT NULL;
GO
