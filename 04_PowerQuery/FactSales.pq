let
    Source = Csv.Document(File.Contents(DataRoot & "\FactSales.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"InvoiceLineID", Int64.Type}, {"InvoiceID", Int64.Type}, {"OrderID", Int64.Type}, {"StockItemID", Int64.Type}, {"InvoiceDate", type date}, {"Quantity", Int64.Type}, {"Revenue", type number}, {"GrossProfit", type number}, {"COGS", type number}}, "en-US")
in
    Typed