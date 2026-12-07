let
    Source = Csv.Document(File.Contents(DataRoot & "\DimSupplier.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"SupplierID", Int64.Type}, {"SupplierName", type text}, {"SupplierCategoryName", type text}, {"PaymentDays", Int64.Type}}, "en-US")
in
    Typed