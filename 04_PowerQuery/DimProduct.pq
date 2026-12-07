let
    Source = Csv.Document(File.Contents(DataRoot & "\DimProduct.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"StockItemID", Int64.Type}, {"StockItemName", type text}, {"CurrentSupplierName", type text}, {"LeadTimeDays", Int64.Type}, {"QuantityPerOuter", Int64.Type}, {"ABC", type text}, {"XYZ", type text}}, "en-US")
in
    Typed