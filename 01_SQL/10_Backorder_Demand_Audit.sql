/* Read-only. Preserve every unique stored line once; restore root-order cohort.
   This is a reconstruction of current records, not an order-version history.
   Run against WideWorldImporters. Original scripts 01-09 are unchanged. */
SET NOCOUNT ON;
WITH OrderTree AS (
 SELECT o.OrderID, o.OrderID AS RootOrderID, o.OrderDate AS OriginalOrderDate,
        o.BackorderOrderID, 0 AS ChainDepth
 FROM Sales.Orders o
 WHERE NOT EXISTS (SELECT 1 FROM Sales.Orders p WHERE p.BackorderOrderID=o.OrderID)
 UNION ALL
 SELECT c.OrderID,p.RootOrderID,p.OriginalOrderDate,c.BackorderOrderID,p.ChainDepth+1
 FROM OrderTree p JOIN Sales.Orders c ON c.OrderID=p.BackorderOrderID
)
SELECT l.OrderLineID,l.OrderID,t.RootOrderID,l.StockItemID,
       t.OriginalOrderDate AS DemandDate,o.OrderDate AS CurrentOrderDate,
       t.ChainDepth,l.Quantity,l.PickedQuantity,
       l.Quantity-l.PickedQuantity AS OpenUnits
FROM OrderTree t JOIN Sales.OrderLines l ON l.OrderID=t.OrderID
JOIN Sales.Orders o ON o.OrderID=l.OrderID
OPTION(MAXRECURSION 100);

/* Invoiced and picked quantities must reconcile at order/SKU grain. */
WITH P AS (
 SELECT OrderID,StockItemID,SUM(CONVERT(bigint,PickedQuantity)) AS Picked
 FROM Sales.OrderLines GROUP BY OrderID,StockItemID
), I AS (
 SELECT h.OrderID,l.StockItemID,SUM(CONVERT(bigint,l.Quantity)) AS Invoiced
 FROM Sales.Invoices h JOIN Sales.InvoiceLines l ON h.InvoiceID=l.InvoiceID
 GROUP BY h.OrderID,l.StockItemID
)
SELECT COALESCE(p.OrderID,i.OrderID) AS OrderID,
       COALESCE(p.StockItemID,i.StockItemID) AS StockItemID,
       COALESCE(p.Picked,0) AS Picked,COALESCE(i.Invoiced,0) AS Invoiced
FROM P FULL JOIN I ON p.OrderID=i.OrderID AND p.StockItemID=i.StockItemID
WHERE COALESCE(p.Picked,0)<>COALESCE(i.Invoiced,0);
