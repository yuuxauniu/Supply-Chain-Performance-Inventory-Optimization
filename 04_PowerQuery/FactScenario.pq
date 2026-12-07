let
    Source = Csv.Document(File.Contents(DataRoot & "\FactScenario.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Headers, {{"StockItemID", Int64.Type}, {"ServiceScenario", type text}, {"ZScore", type number}, {"ReviewDays", Int64.Type}, {"SafetyStockUnits", type number}, {"ScenarioTargetUnits", type number}, {"IllustrativeSurplusUnits", type number}, {"IllustrativeExposureValue", type number}, {"AssumedAnnualHoldingRate", type number}, {"IllustrativeAnnualCarryingCost", type number}, {"SuggestedOrderUnits", type number}}, "en-US")
in
    Typed