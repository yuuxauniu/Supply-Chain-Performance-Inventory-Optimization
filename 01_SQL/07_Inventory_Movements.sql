SELECT
    t.StockItemTransactionID,
    t.StockItemID,
    t.TransactionTypeID,
    a.TransactionTypeName,
    t.TransactionOccurredWhen AS TransactionDate,
    t.Quantity,
    t.CustomerID,
    t.SupplierID,
    t.InvoiceID,
    t.PurchaseOrderID
FROM Warehouse.StockItemTransactions AS t
LEFT JOIN Application.TransactionTypes AS a
    ON t.TransactionTypeID = a.TransactionTypeID
ORDER BY t.StockItemTransactionID;