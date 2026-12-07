SELECT
    h.PurchaseOrderID,
    l.PurchaseOrderLineID,
    h.SupplierID,
    l.StockItemID,
    h.OrderDate,
    h.ExpectedDeliveryDate,
    l.OrderedOuters,
    l.ReceivedOuters,
    l.ExpectedUnitPricePerOuter,
    l.LastReceiptDate,
    l.IsOrderLineFinalized,
    l.OrderedOuters * l.ExpectedUnitPricePerOuter
        AS ExpectedPurchaseValue
FROM Purchasing.PurchaseOrders AS h
INNER JOIN Purchasing.PurchaseOrderLines AS l
    ON h.PurchaseOrderID = l.PurchaseOrderID
ORDER BY h.PurchaseOrderID, l.PurchaseOrderLineID;

-- Final purchase fact table

SELECT
    h.PurchaseOrderID,
    l.PurchaseOrderLineID,
    h.SupplierID,
    l.StockItemID,
    h.OrderDate,
    h.ExpectedDeliveryDate,
    l.OrderedOuters,
    l.ReceivedOuters,
    p.QuantityPerOuter,
    l.OrderedOuters * p.QuantityPerOuter
        AS OrderedUnits,
    l.ReceivedOuters * p.QuantityPerOuter
        AS ReceivedUnits,
    l.ExpectedUnitPricePerOuter,
    l.LastReceiptDate,
    l.IsOrderLineFinalized,
    l.OrderedOuters * l.ExpectedUnitPricePerOuter
        AS ExpectedPurchaseValue
FROM Purchasing.PurchaseOrders AS h
INNER JOIN Purchasing.PurchaseOrderLines AS l
    ON h.PurchaseOrderID = l.PurchaseOrderID
LEFT JOIN Warehouse.StockItems AS p
    ON l.StockItemID = p.StockItemID
ORDER BY h.PurchaseOrderID, l.PurchaseOrderLineID;