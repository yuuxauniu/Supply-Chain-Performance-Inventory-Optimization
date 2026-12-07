let
    Source = Csv.Document(File.Contents(DataRoot & "\FactMovement.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"StockItemTransactionID", Int64.Type}, {"StockItemID", Int64.Type}, {"TransactionTypeID", Int64.Type}, {"Quantity", type number}, {"TransactionDate", type date}}, "en-US")
in
    Typed