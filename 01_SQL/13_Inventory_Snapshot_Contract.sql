SET NOCOUNT ON;
/* LastCostPrice valuation; CU, not an asserted EUR amount. */
SELECT h.StockItemID,h.QuantityOnHand,h.LastCostPrice,h.ReorderLevel,h.TargetStockLevel,
       h.QuantityOnHand*h.LastCostPrice AS SnapshotValue,
       CASE WHEN h.QuantityOnHand>h.TargetStockLevel
            THEN (h.QuantityOnHand-h.TargetStockLevel)*h.LastCostPrice ELSE 0 END AS ReferenceExcessValue,
       h.LastEditedWhen,
       (SELECT MAX(TransactionOccurredWhen) FROM Warehouse.StockItemTransactions) AS LedgerCutoff
FROM Warehouse.StockItemHoldings h;

SELECT l.StockItemID,SUM(CONVERT(bigint,l.Quantity)-l.PickedQuantity) AS SnapshotUnpickedUnits
FROM Sales.OrderLines l GROUP BY l.StockItemID
HAVING SUM(CONVERT(bigint,l.Quantity)-l.PickedQuantity)>0;
