# Supply Chain Performance & Inventory Optimization

A five-page Power BI portfolio built from Microsoft's synthetic WideWorldImporters OLTP sample. The central result is not a claimed saving: **extreme stock, concentrated backlog and invalid historical stock anchors require different decisions**.

![Executive Overview](07_Portfolio/dashboard-1.png)

[Five-page native report PDF](03_PowerBI/SupplyChain_Dashboard.pdf) | [Analytical business report](06_Documentation/Business_Report_EN.pdf)

## What is delivered

- Original Power BI model: **13 tables, 14 relationships, 51 DAX measures, five pages**.
- Source-preserving SQL extraction, typed Power Query imports, reproducible Python analytics and data quality checks.
- Demand-root reconstruction, product-category bridge, supplier completion proxies, ABC/XYZ segmentation and 90/95/99% policy sensitivity.
- Business report, KPI catalogue and quality audit.

## Scope and evidence

| Metric | Verified value |
|---|---:|
| Operational period | 2013-01-01 to 2016-05-31 |
| SKUs | 227 |
| Current stored order lines | 231,412 |
| Invoice lines | 228,265 |
| Purchase lines | 8,367 |
| Stock movement records | 236,667 |
| Net invoice revenue | CU 172,261,341.20 |
| Snapshot stock value | CU 475,279,296.35 |
| SKUs above original target | 221 |
| Unpicked demand | 360,276 units across 9 SKUs |
| Eligible completed purchase lines | 8,358; no late final receipt observed |

CU means dataset monetary units. Figures are synthetic sample results, not current German company data. No EUR conversion, deployed policy or realized savings is claimed.

## Report pages

1. **Executive Overview** — flow KPIs, dated stock snapshot, financial trend and decision brief.
2. **Demand & Inventory** — original-order demand cohorts, picking completion, stock coverage and SKU drill-down.
3. **Supplier Performance** — expected PO value, lead times, eligible completion metrics and open-line exceptions.
4. **Inventory Optimization** — ABC/XYZ, nominal service scenarios, pack-rounded targets and inventory-position-aware orders.
5. **Business Report** — evidence, recommended investigation order and limitations.

## View and reproduce

Browse the dashboard previews below or open the linked PDF. The public showcase includes SQL, Python, Power Query and DAX source, but omits raw exports and the embedded-data PBIX pending redistribution and portability checks.

To regenerate analytical CSVs locally, restore Microsoft's WideWorldImporters OLTP sample, install Python dependencies (`pip install -r requirements.txt`), and run the read-only collector and analytics script:

```powershell
.\automation\Collect-WWI.ps1 -Server localhost -Database WideWorldImporters
python automation/build_analytics.py --source data_exports/YYYYMMDD_HHMMSS
```

Set the Power Query DataRoot parameter to the local generated `02_Data` directory. The supplied queries and DAX definitions document the analytical model; this showcase is not a ready-to-refresh PBIX distribution.

## Dashboard previews

![Page 2](07_Portfolio/dashboard-2.png)

![Page 3](07_Portfolio/dashboard-3.png)

![Page 4](07_Portfolio/dashboard-4.png)

![Page 5](07_Portfolio/dashboard-5.png)

## Model choices that prevent misleading results

- Facts retain distinct grains. There are no joins between transactional facts and no category fan-out.
- Category selection propagates a deduplicated union of SKU keys with TREATAS. Overlapping category rows are not additive.
- Stock and scenarios have one explicit as-of date; date slicers filter flows only.
- Root-order cohorts include every stored backorder line once; no child-order blanket deletion.
- Completed purchase OTIF is explicitly a proxy; nine open lines are unassessed.
- Nine negative implied opening stocks block historical inventory, turnover and DIO.
- Large policy exposure is an illustration, not cash release or realized cost savings.

## Public repository contents

- `01_SQL/`: extraction and audit queries
- `automation/`: extraction and analytical build scripts
- `04_PowerQuery/`, `05_DAX/`: import and measure definitions
- `06_Documentation/`: business report and analytical documentation
- `03_PowerBI/`, `07_Portfolio/`: dashboard PDF and previews

Development used AI assistance alongside user-led SQL exploration, report review and learning. The results are a portfolio demonstration, not production deployment.

## References and attribution

- Data: [Microsoft WideWorldImporters sample](https://github.com/microsoft/sql-server-samples/tree/master/samples/databases/wide-world-importers). Consult the original repository licensing before redistributing source sample files.
- Presentation reference: [Esitty Supply Chain & Demand Analytics](https://github.com/Esitty/Supply_Chain_-_Demand_Analytics_Dashboard). Its data and business figures were not reused. This project replaces its single-table analytical approach with a validated multi-fact model and independently defined KPIs.
- Power BI project structure: [Microsoft PBIP documentation](https://learn.microsoft.com/en-us/power-bi/developer/projects/projects-overview), [report format](https://learn.microsoft.com/en-us/power-bi/developer/projects/projects-report), [semantic model format](https://learn.microsoft.com/en-us/power-bi/developer/projects/projects-dataset).

