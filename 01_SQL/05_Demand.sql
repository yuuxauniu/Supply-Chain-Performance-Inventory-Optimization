SELECT
    h.OrderID,
    l.OrderLineID,
    h.CustomerID,
    l.StockItemID,
    h.OrderDate,
    h.ExpectedDeliveryDate,
    l.Quantity AS OrderedQuantity,
    l.PickedQuantity,
    l.UnitPrice,
    l.PickingCompletedWhen,
    h.BackorderOrderID
FROM Sales.Orders AS h
INNER JOIN Sales.OrderLines AS l
    ON h.OrderID = l.OrderID
ORDER BY h.OrderID, l.OrderLineID;
-- Final customer demand fact table

SELECT
    h.OrderID,
    l.OrderLineID,
    h.CustomerID,
    l.StockItemID,
    h.OrderDate,
    h.ExpectedDeliveryDate,
    l.Quantity AS OrderedQuantity,
    l.PickedQuantity,
    l.UnitPrice,
    l.PickingCompletedWhen,
    h.BackorderOrderID,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM Sales.Orders AS o
            WHERE o.BackorderOrderID = h.OrderID
        )
        THEN 1 ELSE 0
    END AS IsBackorder
FROM Sales.Orders AS h
INNER JOIN Sales.OrderLines AS l
    ON h.OrderID = l.OrderID
ORDER BY h.OrderID, l.OrderLineID;