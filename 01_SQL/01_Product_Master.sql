-- M2.2.1 Product Master Data
-- Extract relevant product attributes
SELECT
    StockItemID,
    StockItemName,
    SupplierID,
    LeadTimeDays,
    QuantityPerOuter,
    UnitPrice,
    RecommendedRetailPrice,
    IsChillerStock
FROM Warehouse.StockItems
ORDER BY StockItemID;