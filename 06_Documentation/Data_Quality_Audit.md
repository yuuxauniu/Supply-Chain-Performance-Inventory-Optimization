# Data quality and KPI feasibility audit

## Provenance and reproducibility

Read-only export from localhost / WideWorldImporters under SQL Server 2025 Enterprise Developer. Export UTC: 2026-12-03T07:26:23Z. Snapshot isolation was disabled; one SERIALIZABLE transaction acquired shared table locks on every exported business table plus product temporal history before streaming results. No DDL or DML was issued. Locks were released on commit. This is a reproducible extraction, not a modification of the original business data.

The source export manifest records file hashes, row counts, source queries and isolation. `build_analytics.py` verifies all 18 source hashes and row counts before analysis. Original SQL 01–09 has an independent byte-for-byte hash inventory. CSV nulls are unquoted empty fields; strings are quoted; all date serialization is invariant. Derived datasets use en-US numeric parsing.

## Source grains

| Extract | Rows | Grain |
|---|---:|---|
| Product | 227 | SKU |
| Product temporal history | 671 | SKU validity version |
| Supplier | 13 | Supplier; only 7 have purchase lines |
| Inventory | 227 | Current SKU snapshot |
| Purchase header / line | 2,074 / 8,367 | PO / PO line |
| Demand header / line | 73,595 / 231,412 | Current order / unique stored order line |
| Invoice header / line | 70,510 / 228,265 | Invoice / invoice line |
| Stock movement | 236,667 | Transaction |
| Category bridge | 442 | Unique SKU/category pair |

## Passing gates

- All checked primary keys are unique and populated; product references are matched.
- Header joins preserve all fact rows; no category flattening multiplies facts.
- Picked quantity equals invoiced quantity by order/SKU; total 8,950,628 units.
- Tax-exclusive revenue + tax agrees with ExtendedPrice within rounding tolerance.
- No invoice is flagged as a credit note in this extract. The pipeline intentionally stops for explicit credit-note review if future data introduces one; it will not silently reverse signs.
- Purchase units equal stock receipt movements at PO/SKU grain; zero mismatched groups.
- Product temporal history has invariant packaging quantities; purchase package IDs agree.
- All backorder children have one parent, exist, and map to an acyclic root chain (maximum depth three).
- Every original file hash matches its extraction receipt.

## Limitations and consequences

| Condition | Evidence | Consequence |
|---|---|---|
| Extreme current stock vs settings | 221 / 227 exceed target; value CU 475.28m | Retain source; flag policy exceptions; do not assert reducible capital |
| Invalid historical stock anchor | 9 negative implied openings | Disable historical stock, turnover, DIO and historical stockout metrics |
| Saturated completion performance | 8,358 completed lines, zero late or short | Completion proxies are descriptive; no lateness-based supplier risk score |
| Open receipts lack final date | 9 lines | Explicit unassessed count; no artificial on-time assignment |
| Actual leads 1–3 days | Mean 1.44 days | Use master leads for conservative illustrative policy; validate operationally |
| Multiple category memberships | 133 SKUs; 442 bridge rows | Separate bridge with measure-level propagation; category totals are not additive |
| Order history is current-state | Backorder-linked current order lines | Root-cohort reconstruction; cannot recover all canceled/amended original intake |
| Sparse daily demand | Daily XYZ all Z | Show aggregation sensitivity; weekly XYZ for segmentation only |
| Financial basis | LastCostPrice and expected PO unit price | Snapshot valuation and expected purchase value; no audited cash/savings/actual-spend assertion |
| Synthetic and historical sample | Operational cutoff 2016, export 2026 | No claim about present-day German industry, service or business scale |

Customer delivery confirmation exists at invoice header grain. It is not automatically customer order-line OTIF. A defensible customer OTIF requires a precise promise version, all shipments per root line/order, delivered quantities, missing confirmation policy and completeness reconciliation. This project deliberately withholds customer OTIF rather than convert header confirmation into a false service guarantee.

Source stored logic contains Website.InvoiceCustomerOrders only for the selected names. It supports the invoice flow but is not evidence of the full simulation/backorder mutation code. Current-line/root-order reconstruction is therefore explicitly documented as a data-supported interpretation, not a recovered order-version ledger.

See `02_Data/QualityChecks.csv` for executable gate results and `02_Data/ReceiptReconciliation.csv` for every compared PO/SKU pair. No negative balance, receipt date or inventory quantity was overwritten to improve the charts.
