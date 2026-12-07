/* Completion proxy only. First-receipt/event OTIF is not available here. */
SET NOCOUNT ON;
WITH Lines AS (
 SELECT h.SupplierID,l.PurchaseOrderLineID,l.OrderedOuters,l.ReceivedOuters,
        h.OrderDate,h.ExpectedDeliveryDate,l.LastReceiptDate,
        l.OrderedOuters*l.ExpectedUnitPricePerOuter AS ExpectedPurchaseValue,
        CASE WHEN l.IsOrderLineFinalized=1 AND l.LastReceiptDate IS NOT NULL
               AND h.ExpectedDeliveryDate IS NOT NULL AND l.LastReceiptDate>=h.OrderDate
             THEN 1 ELSE 0 END AS Eligible
 FROM Purchasing.PurchaseOrders h
 JOIN Purchasing.PurchaseOrderLines l ON l.PurchaseOrderID=h.PurchaseOrderID
)
SELECT SupplierID,COUNT(*) AS PurchaseLines,SUM(Eligible) AS EligibleCompletedLines,
       SUM(CASE WHEN Eligible=1 AND LastReceiptDate<=ExpectedDeliveryDate THEN 1 ELSE 0 END) AS OnTimeCompleted,
       SUM(CASE WHEN Eligible=1 AND ReceivedOuters>=OrderedOuters THEN 1 ELSE 0 END) AS InFullCompleted,
       SUM(CASE WHEN Eligible=1 AND LastReceiptDate<=ExpectedDeliveryDate
                                  AND ReceivedOuters>=OrderedOuters THEN 1 ELSE 0 END) AS OTIFProxyCompleted,
       AVG(CASE WHEN Eligible=1 THEN CONVERT(float,DATEDIFF(day,OrderDate,LastReceiptDate)) END) AS MeanActualLeadDays,
       SUM(ExpectedPurchaseValue) AS ExpectedPurchaseValue
FROM Lines GROUP BY SupplierID;
