# Supply Chain Performance & Inventory Optimization
## Decision brief | WideWorldImporters sample data

**Scope:** 2013-01-01–2016-05-31 operational records. Closing stock dated 2016-05-31, extracted on 2026-12-03. This is a retrospective portfolio study of synthetic Microsoft sample data, not a real employer engagement. **CU** means dataset monetary units; no EUR conversion or German operating footprint is asserted.

### Executive recommendation

Prioritize nine SKU exceptions and inventory reconciliation before making a capital-release commitment. The data simultaneously shows extreme positive stock and concentrated unpicked demand. Existing open purchasing almost offsets that backlog, so a blanket additional purchase would risk duplication. Use the dashboard to identify records for investigation; the evidence does not justify an unrestricted stock reduction or a measured service-improvement claim.

### 1. Excess and shortage coexist

| Observed measure | Result | Interpretation |
|---|---:|---|
| Products | 227 | Stock keeping units, not categories |
| SKUs above original target | 221 | 97.4%; targets are unvalidated reference settings |
| Closing stock units | 30,343,296 | One snapshot, not an inventory trend |
| Closing stock value | CU 475,279,296.35 | QuantityOnHand × LastCostPrice |
| Positive excess over original targets | CU 475,050,108.15 | Diagnostic reference exposure, not realizable cash |
| Unpicked demand | 360,276 units | All concentrated in nine SKUs |
| Physical stock across those nine | 251 units | Does not establish allocation or availability |
| Open purchase quantity | 360,278 units | Across the same nine SKUs |
| SKUs below static reorder level | 2 | Static reorder flags omit seven backlog SKUs |

The nine-SKU aggregate position is 251 + 360,278 − 360,276 = **253 units**, before allocation and timing checks. This is not a service guarantee: aggregate surpluses cannot substitute for another SKU, and order promises may differ. The action is to reconcile customer commitments, open PO quantities and receipt timing at SKU level. Do not equate 360,276 units of backlog with 360,276 units of incremental purchasing need.

The top two stock-value SKUs (8 and 15) represent **15.09%** of snapshot value. A focused validation of these two provides a review covering CU 71,735,179.50 of reported value. That is an audit scope, not a saving. Confirm physical count, package/base units, ownership, allocations and commercial obsolescence before treating positive stock as removable.

### 2. Demand is reconstructed at the original order cohort

There are **231,412 unique stored order lines**, mapped through backorder links to **66,057 root orders**. The longest observed chain has 3 links. All stored line quantities total **9,310,904 units**. Picked quantities and invoiced quantities both total **8,950,628 units**, reconciling at the order/SKU grain, with no exceptions.

Current-state picking completion is **96.13%**. This measures picked / stored requested quantity for an original-order cohort at extraction; it is not first-fill rate, on-time delivery or a historical backlog series. Backorder children contain **646,708 units** (6.95% of stored demand). Excluding all children would discard real demand and fulfilled sales. Retain every unique line once and assign its original cohort through the root-order mapping.

The source does not preserve a complete time-versioned order intake ledger. The model cannot recover canceled demand, earlier quantity amendments or line-by-line transfer history. Root-date assignment is a documented reconstruction from current records. Demand and invoiced sales on the same calendar axis represent different cohorts; their monthly difference is not a calculated stock movement or lost-sales amount.

### 3. Supplier performance has little observed lateness discrimination

**8,367 purchase lines** contain **8,358 eligible completed lines**. All eligible lines have a valid final receipt on or before the expected date, and received outers at least equal ordered outers. The completed-line on-time and in-full completion proxies are therefore **100%**. **Nine open lines with no final receipt are explicitly unassessed**, not counted as on-time receipts.

Final receipt leads average **1.44 calendar days**: 6,215 one-day, 619 two-day and 1,524 three-day observations. These highly compressed sample outcomes cannot establish a reliable future risk ranking. Volume does not establish reliability. The measure uses the PO promise present in the source; original promise revisions and receipt-event timestamps are unavailable at line grain. Partial first-delivery performance cannot be reconstructed from a final date plus cumulative quantities.

Fabrikam accounts for **71.80%** and Litware **28.19%** of expected purchase order value. This identifies concentration for review. It does not prove that the suppliers are interchangeable or that diversification is commercially feasible. Expected PO value is not invoice-confirmed actual spend.

### 4. Historical stock fails its feasibility gate

Purchase receipts converted from outers to units reconcile exactly to stock movement quantities at PO/SKU grain. Packaging history contains only one QuantityPerOuter value per SKU, and purchase package types match the current outer-package type.

Nevertheless, closing stock minus all recorded movements implies a **negative opening balance for nine SKUs**, with a minimum of **-25,010,638 units**. Summed closing stock is 30,343,296 units, whereas recorded net movements total 130,467,680 units. The implied aggregate opening is −100,124,384 units. A nonnegative independently verified opening anchor is absent.

This invalidates a claim that the ledger and snapshot provide a reliable physical stock history. It does not establish the exact cause of the discrepancy. Possible missing processes or sample-generation artifacts are hypotheses, not findings. No source values were altered. Historical inventory, average-inventory turnover, DIO and historical stockout frequency are withheld. The dashboard shows observed flows and a clearly dated closing snapshot instead.

### 5. Quantified optimization sensitivity, with explicit assumptions

ABC uses trailing 90-day COGS (2016-03-03–2016-05-31), ranked descending with deterministic SKU tie-breaking. Items crossing the 80% and 95% cumulative thresholds remain in the preceding class; classifications use cumulative share before the item. Counts: **68 A / 60 B / 99 C**. This prioritizes economic consumption; shortage exceptions override ABC. In this sample all unpicked demand lies in B/C items, so an A-only service review would miss the problem.

Weekly XYZ uses twelve complete seven-day blocks over the last 84 days, including zero demand: X if CV ≤ 0.5, Y if 0.5 < CV ≤ 1, Z if CV > 1, N for no demand. Results are **158 X / 69 Y / 0 Z**. At a daily grain, all 227 are Z under the same thresholds. This demonstrates sensitivity to aggregation, not a reason to manufacture a balanced classification. Daily variance remains the input to the policy illustration.

Illustrative periodic-review target:

`Protection period = master LeadTimeDays + 7 review days`

`Safety stock = z × daily standard deviation × sqrt(protection period)`

`Target = round up [mean daily demand × protection period + safety stock] to QuantityPerOuter`

`Inventory position = closing stock + open purchase units − current unpicked demand`

`Order illustration = pack-rounded max(target − inventory position, 0)`

| Nominal cycle-service input | Summed targets (units) | Positive modelled exposure (CU) | Illustrative additional orders (units) |
|---|---:|---:|---:|
| 90% | 223,839 | 473,194,102.80 | 15,008 |
| 95% (default) | 241,619 | 473,032,720.35 | 16,277 |
| 99% | 275,012 | 472,730,512.25 | 18,634 |

From 95% to 99%, the model adds **33,393 target units**; from 90% to 95%, it adds **17,780**. These are parameter sensitivities, not a demonstrated change in achieved fill rate. The daily demand distribution is not validated as normal, master lead times require confirmation, and no reliable historical stock/service simulation can be run on the failed inventory history.

Exposure is `max(closing stock − unpicked demand − scenario target, 0) × LastCostPrice`. It excludes pending incoming stock from the physically held surplus calculation, while open purchases remain in the order-need calculation. A separate assumed 20% annual holding rate is provided as an educational sensitivity only. The resulting carrying-cost figure is neither an observed expense nor a saving forecast and is deliberately not the executive headline.

### Action plan and evidence needed

| Priority | Action | Quantified scope | Completion evidence |
|---|---|---|---|
| 1 | Reconcile backlog and open POs at SKU/customer level | 9 SKUs; 360,276 unpicked units | Allocations, PO balances and receipt dates independently confirmed |
| 2 | Validate high-value stock and unit conversion | SKU 8 + 15; 15.09% of snapshot value | Count sheets, movement trace, ownership and cost reconciliation |
| 3 | Review current stock rules | 221 target exceptions; only 2 reorder flags | Approved lead times, pack sizes, desired review cadence and service definitions |
| 4 | Pilot scenario policy on validated records | 90 / 95 / 99% sensitivity | Measured realized demand, availability, holding costs and exceptions over a prospective pilot |
| 5 | Replace proxies when event data exists | First receipt, promise versions, order-line shipments | Stable line-level event keys and independently reconciled inventory snapshots |

No operational policy has been deployed; no purchase, stock write-off, savings claim or public publication was performed.
