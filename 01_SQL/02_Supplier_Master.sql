SELECT
    SupplierID,
    SupplierName
FROM Purchasing.Suppliers
ORDER BY SupplierID;
SELECT
    p.StockItemID,
    p.StockItemName,
    p.SupplierID,
    s.SupplierName,
    p.LeadTimeDays
FROM Warehouse.StockItems AS p
LEFT JOIN Purchasing.Suppliers AS s
    ON p.SupplierID = s.SupplierID
ORDER BY p.StockItemID;
-- Data quality check: Product-Supplier relationship
SELECT
    COUNT(*) AS TotalProducts,
    COUNT(s.SupplierID) AS MatchedProducts,
    COUNT(*) - COUNT(s.SupplierID) AS UnmatchedProducts
FROM Warehouse.StockItems AS p
LEFT JOIN Purchasing.Suppliers AS s
    ON p.SupplierID = s.SupplierID;
    -- Final supplier dimension

SELECT
    s.SupplierID,
    s.SupplierName,
    c.SupplierCategoryName,
    s.PaymentDays
FROM Purchasing.Suppliers AS s
LEFT JOIN Purchasing.SupplierCategories AS c
    ON s.SupplierCategoryID = c.SupplierCategoryID
ORDER BY s.SupplierID;