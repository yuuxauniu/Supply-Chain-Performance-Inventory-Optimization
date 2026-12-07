SELECT
    p.StockItemID,
    p.StockItemName,
    h.QuantityOnHand,
    h.LastCostPrice,
    h.ReorderLevel,
    h.TargetStockLevel,
    h.QuantityOnHand * h.LastCostPrice AS InventoryValue
FROM Warehouse.StockItemHoldings AS h
LEFT JOIN Warehouse.StockItems AS p
    ON h.StockItemID = p.StockItemID
ORDER BY InventoryValue DESC;
-- Inventory data quality check
SELECT
    COUNT(*) AS TotalSKUs,
    SUM(CASE WHEN QuantityOnHand < 0
        THEN 1 ELSE 0 END) AS NegativeStock,
    SUM(CASE WHEN QuantityOnHand = 0
        THEN 1 ELSE 0 END) AS ZeroStock,
    SUM(CASE WHEN QuantityOnHand < ReorderLevel
        THEN 1 ELSE 0 END) AS BelowReorderLevel,
    SUM(CASE WHEN QuantityOnHand > TargetStockLevel
        THEN 1 ELSE 0 END) AS AboveTargetLevel,
    SUM(QuantityOnHand * LastCostPrice)
        AS TotalInventoryValue
FROM Warehouse.StockItemHoldings;
-- Investigate abnormal inventory levels
SELECT
    t.TransactionTypeName,
    COUNT(*) AS TransactionCount,
    SUM(m.Quantity) AS NetQuantity
FROM Warehouse.StockItemTransactions AS m
LEFT JOIN Application.TransactionTypes AS t
    ON m.TransactionTypeID = t.TransactionTypeID
WHERE m.StockItemID = 8
GROUP BY t.TransactionTypeName;
-- Final current inventory table

SELECT
    StockItemID,
    QuantityOnHand,
    LastCostPrice,
    ReorderLevel,
    TargetStockLevel,
    BinLocation,
    LastStocktakeQuantity
FROM Warehouse.StockItemHoldings
ORDER BY StockItemID;