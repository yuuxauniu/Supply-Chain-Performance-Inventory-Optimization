-- Product category mapping

SELECT
    m.StockItemID,
    m.StockGroupID,
    g.StockGroupName
FROM Warehouse.StockItemStockGroups AS m
INNER JOIN Warehouse.StockGroups AS g
    ON m.StockGroupID = g.StockGroupID
ORDER BY m.StockItemID, m.StockGroupID;