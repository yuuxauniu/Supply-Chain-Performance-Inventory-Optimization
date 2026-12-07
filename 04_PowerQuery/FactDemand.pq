let
    Source = Csv.Document(File.Contents(DataRoot & "\FactDemand.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"OrderLineID", Int64.Type}, {"OrderID", Int64.Type}, {"RootOrderID", Int64.Type}, {"StockItemID", Int64.Type}, {"DemandDate", type date}, {"CurrentOrderDate", type date}, {"Quantity", Int64.Type}, {"PickedQuantity", Int64.Type}, {"OpenUnits", Int64.Type}, {"IsBackorderChild", Int64.Type}}, "en-US")
in
    Typed