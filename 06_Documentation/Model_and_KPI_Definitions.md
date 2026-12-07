# Model and KPI definitions

## Semantic model

13 tables, 14 single-direction relationships, 51 explicit DAX measures. FactDemand, FactSales, FactPurchase and FactMovement retain their transactional grains. FactInventory is one closing row per SKU. FactScenario is one row per SKU/service scenario. DimProduct, DimDate, DimSupplier, DimCategory and DimScenario provide conformed attributes. BridgeProductCategory contains unique product/category pairs. KPI is a dedicated measure table with a hidden one-row anchor.

- DimProduct filters six facts and the category bridge.
- DimDate filters demand by reconstructed root date, sales by invoice date, purchases by PO date and movement by transaction date.
- Inventory and scenario facts deliberately have no date relationship. Their stock date is fixed at 2016-05-31; the date slicer does not fabricate a new stock snapshot.
- DimSupplier filters purchasing only. CurrentSupplierName is a product attribute for master-data context, not a claim that the current master supplier made all historical deliveries.
- DimCategory filters the bridge. Explicit measures use `KEEPFILTERS(TREATAS(VALUES(BridgeProductCategory[StockItemID]), DimProduct[StockItemID]))` to propagate the union of selected product keys. No bidirectional or fact-to-fact relationship is needed.
- A SKU in two categories contributes to both category rows; their sum can exceed the distinct overall total. Do not add category results. Multi-select is a union of SKU keys, not a sum of category subtotals.
- DimScenario filters FactScenario. `SELECTEDVALUE(...,"95%")` defaults policy measures to 95% when no single scenario is selected. Multi-select also falls back to 95%; use single-scenario selection when comparing the displayed policy.

## Core metric contracts

| Metric | Definition | Filter/date behavior and limit |
|---|---|---|
| Net revenue | Sum invoice line Quantity × UnitPrice | Tax exclusive; invoice date; no credit notes observed |
| Gross profit | Sum stored LineProfit | Invoice date; source-defined gross profit |
| Gross margin | Total profit / total revenue | Ratio of totals, not average line margin |
| Demand units | Sum unique current stored line Quantity | Root-order date; child lines retained once |
| Picking completion | Picked / stored requested units | Snapshot completion for selected cohorts; not first-fill |
| Outstanding demand | Sum Quantity − PickedQuantity | At extraction; month selection restricts root cohorts, not historical balance |
| Stock value | Sum QuantityOnHand × LastCostPrice | Fixed closing snapshot; CU |
| Reference excess | Sum max(on hand − original target,0) × cost | Exception exposure; not savings |
| Coverage days | Stock units / fixed trailing mean daily demand | Ratio of sums at totals; no historical availability interpretation |
| Median SKU coverage | Median per-SKU coverage | Different from portfolio ratio; 5,550.68 days full extract |
| Expected purchase value | OrderedOuters × ExpectedUnitPricePerOuter | PO-date basis; not invoice spend |
| Purchase receipt quantity ratio | Received base units / ordered base units | Includes open lines; not customer fill rate |
| Completed-line eligible | Finalized + final receipt + expected date + nonnegative lead | Shared denominator for completion proxies |
| Completed on-time | Eligible lines with LastReceiptDate ≤ ExpectedDeliveryDate / eligible | Final completion proxy; expected dates compared as calendar dates |
| Completed in-full | Eligible lines with cumulative received ≥ ordered / eligible | Does not prove complete first delivery |
| Completed OTIF proxy | Eligible lines satisfying both / eligible | Line-level completion proxy, not true event OTIF |
| Mean actual lead | Mean LastReceiptDate − OrderDate | Calendar days; missing receipts excluded, no artificial lead for open lines |
| ABC | 90-day COGS descending; cumulative-before-item <80% A, <95% B, else C | Static at cutoff; demand/service exceptions override financial ranking |
| Weekly XYZ | CV of 12 complete seven-day demand blocks; ≤0.5 X, ≤1 Y, >1 Z | Trailing84 days; no-demand N; calendar zeroes retained |
| Policy target | Pack-rounded mean×(master lead+7) + z×daily σ×sqrt(master lead+7) | Nominal normal-demand scenario; not calibrated service outcome |
| Scenario order units | Pack-rounded max(target − stock − on-order + unpicked,0) | Fixed as-of; no automatic purchase instruction |
| Illustrative exposure | Sum max(stock − unpicked − policy target,0) × LastCostPrice | Physically held stock; pending inbound excluded from this exposure |
| Illustrative carrying cost | Exposure × assumed 20% per annum | Assumption only; neither observed cost nor savings |

All 51 exact expressions, formats and display folders are in `KPI_Catalog.csv` and `05_DAX/Measures.dax`. Power Query scripts are in `04_PowerQuery`; the typed CSV import preserves the SQL extract and separates source data from computed analytics. `DataRoot` is the only machine-specific import parameter.

## Quality decisions

Historical inventory, turnover, DIO, lost sales, historical stockout rate and true receipt/customer OTIF are intentionally absent. There is no reliable history/calibration for them. The project is deeper because it tests feasibility rather than adding unsupported KPIs.

Native Power BI visual themes, page layout and category propagation were generated as source files, then loaded and refreshed in the installed Power BI Desktop for verification. A text-format JSON model passing serialization alone is insufficient; live data refresh and report rendering are separate acceptance checks.
