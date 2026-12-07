-- Data profiling: source table row counts

SELECT 'Product' AS DataTable, COUNT(*) AS RecordCount
FROM Warehouse.StockItems

UNION ALL

SELECT 'Supplier', COUNT(*)
FROM Purchasing.Suppliers

UNION ALL

SELECT 'Current Inventory', COUNT(*)
FROM Warehouse.StockItemHoldings

UNION ALL

SELECT 'Purchase Lines', COUNT(*)
FROM Purchasing.PurchaseOrderLines

UNION ALL

SELECT 'Demand Lines', COUNT(*)
FROM Sales.OrderLines

UNION ALL

SELECT 'Sales Lines', COUNT(*)
FROM Sales.InvoiceLines

UNION ALL

SELECT 'Inventory Movements', COUNT(*)
FROM Warehouse.StockItemTransactions;
-- Data quality check: transaction date ranges

SELECT
    'Purchase' AS DataTable,
    MIN(OrderDate) AS StartDate,
    MAX(OrderDate) AS EndDate
FROM Purchasing.PurchaseOrders

UNION ALL

SELECT
    'Demand',
    MIN(OrderDate),
    MAX(OrderDate)
FROM Sales.Orders

UNION ALL

SELECT
    'Sales',
    MIN(InvoiceDate),
    MAX(InvoiceDate)
FROM Sales.Invoices

UNION ALL

SELECT
    'Inventory Movements',
    MIN(TransactionOccurredWhen),
    MAX(TransactionOccurredWhen)
FROM Warehouse.StockItemTransactions;
-- Data quality check: primary key uniqueness

SELECT 'Product' AS DataTable,
    COUNT(*) - COUNT(DISTINCT StockItemID) AS KeyIssues
FROM Warehouse.StockItems

UNION ALL

SELECT 'Supplier',
    COUNT(*) - COUNT(DISTINCT SupplierID)
FROM Purchasing.Suppliers

UNION ALL

SELECT 'Current Inventory',
    COUNT(*) - COUNT(DISTINCT StockItemID)
FROM Warehouse.StockItemHoldings

UNION ALL

SELECT 'Purchase Lines',
    COUNT(*) - COUNT(DISTINCT PurchaseOrderLineID)
FROM Purchasing.PurchaseOrderLines

UNION ALL

SELECT 'Demand Lines',
    COUNT(*) - COUNT(DISTINCT OrderLineID)
FROM Sales.OrderLines

UNION ALL

SELECT 'Sales Lines',
    COUNT(*) - COUNT(DISTINCT InvoiceLineID)
FROM Sales.InvoiceLines

UNION ALL

SELECT 'Inventory Movements',
    COUNT(*) - COUNT(DISTINCT StockItemTransactionID)
FROM Warehouse.StockItemTransactions;


-- Data quality check: unmatched order lines

SELECT 'Purchase' AS DataTable,
    COUNT(*) AS UnmatchedRecords
FROM Purchasing.PurchaseOrderLines AS l
LEFT JOIN Purchasing.PurchaseOrders AS h
    ON l.PurchaseOrderID = h.PurchaseOrderID
WHERE h.PurchaseOrderID IS NULL

UNION ALL

SELECT 'Demand', COUNT(*)
FROM Sales.OrderLines AS l
LEFT JOIN Sales.Orders AS h
    ON l.OrderID = h.OrderID
WHERE h.OrderID IS NULL

UNION ALL

SELECT 'Sales', COUNT(*)
FROM Sales.InvoiceLines AS l
LEFT JOIN Sales.Invoices AS h
    ON l.InvoiceID = h.InvoiceID
WHERE h.InvoiceID IS NULL;

-- Product category relationship check

SELECT
    COUNT(*) AS TotalProducts,
    SUM(CASE WHEN CategoryCount = 0
        THEN 1 ELSE 0 END) AS NoCategory,
    SUM(CASE WHEN CategoryCount = 1
        THEN 1 ELSE 0 END) AS SingleCategory,
    SUM(CASE WHEN CategoryCount > 1
        THEN 1 ELSE 0 END) AS MultipleCategories
FROM (
    SELECT
        p.StockItemID,
        COUNT(g.StockGroupID) AS CategoryCount
    FROM Warehouse.StockItems AS p
    LEFT JOIN Warehouse.StockItemStockGroups AS g
        ON p.StockItemID = g.StockItemID
    GROUP BY p.StockItemID
) AS c;


-- Purchase packaging unit check

SELECT
    QuantityPerOuter,
    COUNT(*) AS ProductCount
FROM Warehouse.StockItems
GROUP BY QuantityPerOuter
ORDER BY QuantityPerOuter;
-- Purchase KPI feasibility check

SELECT
    COUNT(*) AS TotalPurchaseLines,
    SUM(CASE WHEN l.LastReceiptDate IS NULL
        THEN 1 ELSE 0 END) AS MissingReceiptDate,
    SUM(CASE WHEN h.ExpectedDeliveryDate IS NULL
        THEN 1 ELSE 0 END) AS MissingExpectedDate,
    SUM(CASE WHEN l.ReceivedOuters < l.OrderedOuters
        THEN 1 ELSE 0 END) AS UnderDelivered,
    SUM(CASE WHEN l.ReceivedOuters > l.OrderedOuters
        THEN 1 ELSE 0 END) AS OverDelivered,
    SUM(CASE WHEN l.LastReceiptDate > h.ExpectedDeliveryDate
        THEN 1 ELSE 0 END) AS LateReceipt,
    SUM(CASE WHEN l.IsOrderLineFinalized = 0
        THEN 1 ELSE 0 END) AS OpenLines,
    SUM(CASE WHEN l.LastReceiptDate < h.OrderDate
        THEN 1 ELSE 0 END) AS InvalidReceiptDate
FROM Purchasing.PurchaseOrderLines AS l
INNER JOIN Purchasing.PurchaseOrders AS h
    ON l.PurchaseOrderID = h.PurchaseOrderID;
    -- Customer demand feasibility check

SELECT
    COUNT(*) AS TotalDemandLines,
    SUM(CASE WHEN l.PickedQuantity < l.Quantity
        THEN 1 ELSE 0 END) AS UnderPickedLines,
    SUM(CASE WHEN l.PickedQuantity > l.Quantity
        THEN 1 ELSE 0 END) AS OverPickedLines,
    SUM(CASE WHEN l.PickingCompletedWhen IS NULL
        THEN 1 ELSE 0 END) AS UnfinishedPicking,
    SUM(CASE WHEN h.BackorderOrderID IS NOT NULL
        THEN 1 ELSE 0 END) AS LinesWithBackorderLink
FROM Sales.OrderLines AS l
INNER JOIN Sales.Orders AS h
    ON l.OrderID = h.OrderID;


-- Sales credit note check

SELECT
    h.IsCreditNote,
    COUNT(*) AS RecordCount,
    SUM(l.Quantity) AS TotalQuantity,
    SUM(l.Quantity * l.UnitPrice) AS Revenue,
    SUM(l.LineProfit) AS GrossProfit
FROM Sales.Invoices AS h
INNER JOIN Sales.InvoiceLines AS l
    ON h.InvoiceID = l.InvoiceID
GROUP BY h.IsCreditNote;

-- 1. Backorder relationship check

SELECT
    COUNT(*) AS LinkedOrders,
    COUNT(DISTINCT BackorderOrderID) AS LinkedBackorders
FROM Sales.Orders
WHERE BackorderOrderID IS NOT NULL;


-- 2. Historical packaging consistency

SELECT
    StockItemID,
    COUNT(DISTINCT QuantityPerOuter) AS PackagingVersions
FROM Warehouse.StockItems
FOR SYSTEM_TIME ALL
GROUP BY StockItemID
HAVING COUNT(DISTINCT QuantityPerOuter) > 1;


-- 3. Actual purchase lead time distribution

SELECT
    DATEDIFF(DAY, h.OrderDate, l.LastReceiptDate)
        AS ActualLeadTimeDays,
    COUNT(*) AS PurchaseLineCount
FROM Purchasing.PurchaseOrders AS h
INNER JOIN Purchasing.PurchaseOrderLines AS l
    ON h.PurchaseOrderID = l.PurchaseOrderID
WHERE l.LastReceiptDate IS NOT NULL
GROUP BY DATEDIFF(DAY, h.OrderDate, l.LastReceiptDate)
ORDER BY ActualLeadTimeDays;
-- Final product relationship validation

SELECT 'Inventory' AS DataTable,
    COUNT(*) AS UnmatchedProducts
FROM Warehouse.StockItemHoldings AS h
LEFT JOIN Warehouse.StockItems AS p
    ON h.StockItemID = p.StockItemID
WHERE p.StockItemID IS NULL

UNION ALL

SELECT 'Purchase', COUNT(*)
FROM Purchasing.PurchaseOrderLines AS l
LEFT JOIN Warehouse.StockItems AS p
    ON l.StockItemID = p.StockItemID
WHERE p.StockItemID IS NULL

UNION ALL

SELECT 'Demand', COUNT(*)
FROM Sales.OrderLines AS l
LEFT JOIN Warehouse.StockItems AS p
    ON l.StockItemID = p.StockItemID
WHERE p.StockItemID IS NULL

UNION ALL

SELECT 'Sales', COUNT(*)
FROM Sales.InvoiceLines AS l
LEFT JOIN Warehouse.StockItems AS p
    ON l.StockItemID = p.StockItemID
WHERE p.StockItemID IS NULL

UNION ALL

SELECT 'Inventory Movements', COUNT(*)
FROM Warehouse.StockItemTransactions AS t
LEFT JOIN Warehouse.StockItems AS p
    ON t.StockItemID = p.StockItemID
WHERE p.StockItemID IS NULL;