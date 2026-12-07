let
    Source = Csv.Document(File.Contents(DataRoot & "\FactPurchase.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"PurchaseOrderLineID", Int64.Type}, {"PurchaseOrderID", Int64.Type}, {"SupplierID", Int64.Type}, {"StockItemID", Int64.Type}, {"OrderDate", type date}, {"ExpectedDeliveryDate", type date}, {"LastReceiptDate", type date}, {"OrderedUnits", Int64.Type}, {"ReceivedUnits", Int64.Type}, {"ExpectedPurchaseValue", type number}, {"ActualLeadDays", type number}, {"PromisedLeadDays", Int64.Type}, {"CompletedEligible", Int64.Type}, {"OnTimeCompleted", Int64.Type}, {"InFullCompleted", Int64.Type}, {"OTIFProxyCompleted", Int64.Type}, {"OpenOrderedUnits", Int64.Type}}, "en-US")
in
    Typed