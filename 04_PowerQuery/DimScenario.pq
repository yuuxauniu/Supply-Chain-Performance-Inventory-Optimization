let
    Source = Csv.Document(File.Contents(DataRoot & "\DimScenario.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"ServiceScenario", type text}}, "en-US")
in
    Typed