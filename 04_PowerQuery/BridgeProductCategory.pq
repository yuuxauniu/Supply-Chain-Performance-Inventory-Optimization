let
    Source = Csv.Document(File.Contents(DataRoot & "\BridgeProductCategory.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"StockItemID", Int64.Type}, {"StockGroupID", Int64.Type}}, "en-US")
in
    Typed