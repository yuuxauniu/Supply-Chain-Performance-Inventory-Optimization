-- M2.2.5 Sales Performance Analysis
-- Extract invoice line records

SELECT
    h.InvoiceID,
    l.InvoiceLineID,
    h.OrderID,
    h.CustomerID,
    l.StockItemID,
    h.InvoiceDate,
    h.IsCreditNote,
    l.Quantity AS QuantitySold,
    l.UnitPrice,
    l.TaxRate,
    l.Quantity * l.UnitPrice AS Revenue,
    l.TaxAmount,
    l.ExtendedPrice,
    l.LineProfit AS GrossProfit,
    l.Quantity * l.UnitPrice - l.LineProfit AS CostOfGoodsSold
FROM Sales.Invoices AS h
INNER JOIN Sales.InvoiceLines AS l
    ON h.InvoiceID = l.InvoiceID
ORDER BY h.InvoiceID, l.InvoiceLineID;