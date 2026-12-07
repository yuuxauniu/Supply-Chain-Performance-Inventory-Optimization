SET NOCOUNT ON;
/* Negative implied openings invalidate an anchored historical inventory series.
   No inventory balance is corrected or overwritten by this diagnostic. */
WITH NetMovement AS (
 SELECT StockItemID,SUM(Quantity) AS LedgerNetUnits
 FROM Warehouse.StockItemTransactions GROUP BY StockItemID
)
SELECT h.StockItemID,h.QuantityOnHand,m.LedgerNetUnits,
       h.QuantityOnHand-COALESCE(m.LedgerNetUnits,0) AS ImpliedOpeningUnits,
       CASE WHEN h.QuantityOnHand-COALESCE(m.LedgerNetUnits,0)<0
            THEN 'UNSUPPORTED HISTORY' ELSE 'ANCHOR NOT INDEPENDENTLY VERIFIED' END AS Assessment
FROM Warehouse.StockItemHoldings h LEFT JOIN NetMovement m ON m.StockItemID=h.StockItemID;

/* Validate purchase-to-ledger unit conversion at PO/SKU grain. */
WITH P AS (
 SELECT l.PurchaseOrderID,l.StockItemID,
        SUM(CONVERT(bigint,l.ReceivedOuters)*p.QuantityPerOuter) AS ReceivedUnits
 FROM Purchasing.PurchaseOrderLines l
 JOIN Warehouse.StockItems p ON p.StockItemID=l.StockItemID
 GROUP BY l.PurchaseOrderID,l.StockItemID
), M AS (
 SELECT PurchaseOrderID,StockItemID,SUM(Quantity) AS ReceiptUnits
 FROM Warehouse.StockItemTransactions WHERE PurchaseOrderID IS NOT NULL
 GROUP BY PurchaseOrderID,StockItemID
)
SELECT COALESCE(p.PurchaseOrderID,m.PurchaseOrderID) AS PurchaseOrderID,
       COALESCE(p.StockItemID,m.StockItemID) AS StockItemID,
       COALESCE(p.ReceivedUnits,0) AS PurchaseUnits,COALESCE(m.ReceiptUnits,0) AS MovementUnits
FROM P FULL JOIN M ON p.PurchaseOrderID=m.PurchaseOrderID AND p.StockItemID=m.StockItemID
WHERE COALESCE(p.ReceivedUnits,0)<>COALESCE(m.ReceiptUnits,0);

SELECT StockItemID,COUNT(DISTINCT QuantityPerOuter) AS PackagingVersions
FROM Warehouse.StockItems FOR SYSTEM_TIME ALL
GROUP BY StockItemID HAVING COUNT(DISTINCT QuantityPerOuter)>1;
