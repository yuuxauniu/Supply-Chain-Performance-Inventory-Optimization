"""Reproducible, source-preserving WWI portfolio pipeline. Python 3 + pandas/numpy."""
from __future__ import annotations
import argparse, hashlib, json, math
from pathlib import Path
import numpy as np
import pandas as pd

ROOT=Path(__file__).resolve().parents[1]
def build(source: Path):
    out=ROOT/'02_Data'; out.mkdir(exist_ok=True)
    manifest=json.loads((source/'manifest.json').read_text(encoding='utf-8-sig'))
    assert manifest['Status']=='COMPLETE'
    data={}
    checks=[]
    def check(name, passed, detail, severity='error'):
        checks.append(dict(Check=name,Status='PASS' if passed else 'REVIEW',Severity=severity,Detail=str(detail)))
    for t in manifest['Tables']:
        p=source/t['File']; digest=hashlib.sha256(p.read_bytes()).hexdigest()
        assert digest.upper()==t['SHA256'],f"Source hash mismatch {p}"
        data[t['Table']]=pd.read_csv(p)
        assert len(data[t['Table']])==t['Rows']
    p=data['Product']; inv=data['Inventory']; ph=data['PurchaseHeader']; pl=data['PurchaseLine']
    oh=data['DemandHeader']; ol=data['DemandLine']; ih=data['InvoiceHeader']; il=data['InvoiceLine']; mov=data['Movement']
    for name,key in [('Product','StockItemID'),('Inventory','StockItemID'),('PurchaseHeader','PurchaseOrderID'),('PurchaseLine','PurchaseOrderLineID'),('DemandHeader','OrderID'),('DemandLine','OrderLineID'),('InvoiceHeader','InvoiceID'),('InvoiceLine','InvoiceLineID'),('Movement','StockItemTransactionID')]:
        check(name+' primary key',data[name][key].notna().all() and data[name][key].is_unique,len(data[name]))
    for name in ['Inventory','PurchaseLine','DemandLine','InvoiceLine','Movement','ProductCategory']:
        check(name+' product foreign key',data[name].StockItemID.isin(p.StockItemID).all(),(~data[name].StockItemID.isin(p.StockItemID)).sum())
    dates=lambda s:pd.to_datetime(s,format='ISO8601',errors='coerce')
    end=dates(mov.TransactionOccurredWhen).max().normalize()
    start=min(dates(oh.OrderDate).min(),dates(ih.InvoiceDate).min()).normalize()
    parent={int(r.BackorderOrderID):int(r.OrderID) for r in oh.itertuples() if pd.notna(r.BackorderOrderID)}
    check('Backorder child is unique',oh.BackorderOrderID.dropna().is_unique,len(parent))
    check('Backorder child exists',set(parent).issubset(set(oh.OrderID)),len(parent))
    roots={}; depths={}
    for oid in oh.OrderID:
        node=int(oid); visited=set(); depth=0
        while node in parent:
            if node in visited: raise ValueError('Backorder cycle')
            visited.add(node); node=parent[node]; depth+=1
        roots[int(oid)]=node; depths[int(oid)]=depth
    hdr=oh.copy(); hdr['RootOrderID']=hdr.OrderID.map(roots); hdr['BackorderDepth']=hdr.OrderID.map(depths)
    root_dates=oh.set_index('OrderID').OrderDate
    hdr['DemandDate']=dates(hdr.RootOrderID.map(root_dates)).dt.normalize()
    demand=ol.merge(hdr[['OrderID','RootOrderID','BackorderDepth','DemandDate','OrderDate','ExpectedDeliveryDate']],on='OrderID',validate='many_to_one')
    demand['CurrentOrderDate']=dates(demand.OrderDate).dt.normalize()
    demand['OpenUnits']=demand.Quantity-demand.PickedQuantity
    demand['IsBackorderChild']=(demand.BackorderDepth>0).astype(int)
    check('No overpicked or negative demand',((demand.OpenUnits>=0)&(demand.Quantity>=0)).all(),int((demand.OpenUnits<0).sum()))
    check('Demand-root mapping complete',demand.RootOrderID.notna().all(),len(set(roots.values())))
    sales=il.merge(ih[['InvoiceID','OrderID','InvoiceDate','IsCreditNote','ConfirmedDeliveryTime']],on='InvoiceID',validate='many_to_one')
    sales['Revenue']=sales.Quantity*sales.UnitPrice; sales['GrossProfit']=sales.LineProfit
    sales['COGS']=sales.Revenue-sales.GrossProfit; sales['InvoiceDate']=dates(sales.InvoiceDate).dt.normalize()
    check('Invoice tax reconciliation',np.isclose(sales.Revenue+sales.TaxAmount,sales.ExtendedPrice,atol=.011).all(),float((sales.Revenue+sales.TaxAmount-sales.ExtendedPrice).abs().max()))
    check('Credit note applicability',not ih.IsCreditNote.any(),f'{ih.IsCreditNote.sum()} credit notes. If present, sign policy must be reviewed.')
    picks=demand.groupby(['OrderID','StockItemID']).PickedQuantity.sum()
    billed=sales.groupby(['OrderID','StockItemID']).Quantity.sum()
    rec=pd.concat([picks.rename('Picked'),billed.rename('Billed')],axis=1).fillna(0)
    check('Picked vs invoiced by order and SKU',np.isclose(rec.Picked,rec.Billed).all(),{'mismatched_groups':int((~np.isclose(rec.Picked,rec.Billed)).sum()),'total_difference':float((rec.Picked-rec.Billed).sum())})
    pur=pl.merge(ph[['PurchaseOrderID','SupplierID','OrderDate','ExpectedDeliveryDate']],on='PurchaseOrderID',validate='many_to_one').merge(p[['StockItemID','QuantityPerOuter','OuterPackageID']],on='StockItemID',validate='many_to_one')
    for c in ['OrderDate','ExpectedDeliveryDate','LastReceiptDate']: pur[c]=dates(pur[c]).dt.normalize()
    pur['OrderedUnits']=pur.OrderedOuters*pur.QuantityPerOuter; pur['ReceivedUnits']=pur.ReceivedOuters*pur.QuantityPerOuter
    pur['ExpectedPurchaseValue']=pur.OrderedOuters*pur.ExpectedUnitPricePerOuter
    pur['ActualLeadDays']=(pur.LastReceiptDate-pur.OrderDate).dt.days
    pur['PromisedLeadDays']=(pur.ExpectedDeliveryDate-pur.OrderDate).dt.days
    pur['CompletedEligible']=(pur.IsOrderLineFinalized&pur.LastReceiptDate.notna()&pur.ExpectedDeliveryDate.notna()&(pur.ActualLeadDays>=0)).astype(int)
    pur['OnTimeCompleted']=((pur.CompletedEligible==1)&(pur.LastReceiptDate<=pur.ExpectedDeliveryDate)).astype(int)
    pur['InFullCompleted']=((pur.CompletedEligible==1)&(pur.ReceivedOuters>=pur.OrderedOuters)).astype(int)
    pur['OTIFProxyCompleted']=((pur.OnTimeCompleted==1)&(pur.InFullCompleted==1)).astype(int)
    pur['OpenOrderedUnits']=np.where(~pur.IsOrderLineFinalized,np.maximum(pur.OrderedUnits-pur.ReceivedUnits,0),0)
    history=data['ProductHistory']
    check('Historical packaging invariant',history.groupby('StockItemID').QuantityPerOuter.nunique().max()==1,'Maximum distinct QuantityPerOuter per SKU: '+str(history.groupby('StockItemID').QuantityPerOuter.nunique().max()))
    check('Purchase packaging matches master',pur.PackageTypeID.eq(pur.OuterPackageID).all(),int(pur.PackageTypeID.ne(pur.OuterPackageID).sum()))
    check('Observed late receipts',True,int(((pur.CompletedEligible==1)&(pur.OnTimeCompleted==0)).sum()),'info')
    check('No lead-time discrimination',pur.loc[pur.CompletedEligible==1,'ActualLeadDays'].nunique()>3,pur.ActualLeadDays.value_counts().to_dict(),'limitation')
    # One common inventory date: source ledger cutoff, never wall-clock 2026.
    inventory=inv.merge(p[['StockItemID','StockItemName','SupplierID','LeadTimeDays','QuantityPerOuter']],on='StockItemID',validate='one_to_one')
    inventory['SnapshotDate']=end
    inventory['InventoryValue']=inventory.QuantityOnHand*inventory.LastCostPrice
    inventory['ReferenceExcessUnits']=(inventory.QuantityOnHand-inventory.TargetStockLevel).clip(lower=0)
    inventory['ReferenceExcessValue']=inventory.ReferenceExcessUnits*inventory.LastCostPrice
    net=mov.groupby('StockItemID').Quantity.sum()
    inventory['LedgerNetUnits']=inventory.StockItemID.map(net).fillna(0)
    inventory['ImpliedOpeningUnits']=inventory.QuantityOnHand-inventory.LedgerNetUnits
    check('Historical stock opening anchor feasible',(inventory.ImpliedOpeningUnits>=0).all(),{'negative_opening_skus':int((inventory.ImpliedOpeningUnits<0).sum()),'minimum_implied_opening':float(inventory.ImpliedOpeningUnits.min())},'limitation')
    # Separate physical stock flows; compare purchase receipts in base units by PO/SKU.
    receipt=mov[mov.PurchaseOrderID.notna()].groupby(['PurchaseOrderID','StockItemID']).Quantity.sum()
    receipt_expected=pur.groupby(['PurchaseOrderID','StockItemID']).ReceivedUnits.sum()
    receipt_rec=pd.concat([receipt.rename('LedgerReceiptUnits'),receipt_expected.rename('PurchaseReceivedUnits')],axis=1).fillna(0)
    receipt_rec['Difference']=receipt_rec.LedgerReceiptUnits-receipt_rec.PurchaseReceivedUnits
    check('Receipt units reconcile to movement ledger',np.isclose(receipt_rec.Difference,0).all(),{'mismatched_po_sku_groups':int((~np.isclose(receipt_rec.Difference,0)).sum()),'net_difference':float(receipt_rec.Difference.sum())},'limitation')
    # Root-order cohorts include moved backorder lines, retaining every unique OrderLineID once.
    cal=pd.date_range(end-pd.Timedelta(days=89),end)
    daily=demand[demand.DemandDate.between(cal.min(),end)].groupby(['DemandDate','StockItemID']).Quantity.sum().unstack(fill_value=0).reindex(index=cal,columns=p.StockItemID,fill_value=0)
    previous=demand[demand.DemandDate.between(end-pd.Timedelta(days=179),end-pd.Timedelta(days=90))].groupby('StockItemID').Quantity.sum()
    recent_sales=sales[sales.InvoiceDate.between(cal.min(),end)].groupby('StockItemID').agg(Revenue90=('Revenue','sum'),COGS90=('COGS','sum'),SoldUnits90=('Quantity','sum'))
    inventory=inventory.merge(recent_sales,on='StockItemID',how='left').fillna({'Revenue90':0,'COGS90':0,'SoldUnits90':0})
    inventory['Demand90']=inventory.StockItemID.map(daily.sum()).fillna(0)
    inventory['DemandPrevious90']=inventory.StockItemID.map(previous).fillna(0)
    inventory['DailyMean90']=inventory.StockItemID.map(daily.mean()).fillna(0)
    inventory['DailyStd90']=inventory.StockItemID.map(daily.std(ddof=1)).fillna(0)
    inventory['CV90']=inventory.DailyStd90.div(inventory.DailyMean90.replace(0,np.nan))
    week_calendar=pd.date_range(end-pd.Timedelta(days=83),end)
    week_daily=demand[demand.DemandDate.isin(week_calendar)].groupby(['DemandDate','StockItemID']).Quantity.sum().unstack(fill_value=0).reindex(index=week_calendar,columns=p.StockItemID,fill_value=0)
    weeks=week_daily.groupby(np.arange(84)//7).sum()
    weekly_cv=weeks.std(ddof=1).div(weeks.mean().replace(0,np.nan))
    inventory['WeeklyCV84']=inventory.StockItemID.map(weekly_cv)
    inventory['DemandChangePct']=inventory.Demand90.div(inventory.DemandPrevious90.replace(0,np.nan))-1
    inventory['CoverageDays90']=inventory.QuantityOnHand.div(inventory.DailyMean90.replace(0,np.nan))
    inventory['OpenDemandUnits']=inventory.StockItemID.map(demand.groupby('StockItemID').OpenUnits.sum()).fillna(0)
    inventory['OpenPurchaseUnits']=inventory.StockItemID.map(pur.groupby('StockItemID').OpenOrderedUnits.sum()).fillna(0)
    first=demand.groupby('StockItemID').DemandDate.min()
    inventory['ObservedDemandDays']=((end-inventory.StockItemID.map(first)).dt.days+1).fillna(0).clip(lower=0)
    inventory['DataEligible']=(inventory.ObservedDemandDays>=90)&(inventory.DailyMean90>0)
    ranking=inventory.sort_values(['COGS90','StockItemID'],ascending=[False,True]).copy()
    before=(ranking.COGS90.cumsum()-ranking.COGS90)/ranking.COGS90.sum()
    ranking['ABC']=np.select([before<.8,before<.95],['A','B'],default='C')
    inventory=inventory.merge(ranking[['StockItemID','ABC']],on='StockItemID',validate='one_to_one')
    inventory['DailyXYZ']=np.select([inventory.DailyMean90.eq(0),inventory.CV90.le(.5),inventory.CV90.le(1)],['N','X','Y'],default='Z')
    inventory['XYZ']=np.select([inventory.DailyMean90.eq(0),inventory.WeeklyCV84.le(.5),inventory.WeeklyCV84.le(1)],['N','X','Y'],default='Z')
    scenarios=[]
    for service,z in [('90%',1.281551566),('95%',1.644853627),('99%',2.326347874)]:
        s=inventory.copy(); s['ServiceScenario']=service; s['ZScore']=z; s['ReviewDays']=7
        s['SafetyStockUnits']=z*s.DailyStd90*np.sqrt(s.LeadTimeDays+s.ReviewDays)
        s['ScenarioTargetUnits']=np.ceil((s.DailyMean90*(s.LeadTimeDays+s.ReviewDays)+s.SafetyStockUnits)/s.QuantityPerOuter)*s.QuantityPerOuter
        s.loc[~s.DataEligible,['SafetyStockUnits','ScenarioTargetUnits']]=np.nan
        s['IllustrativeSurplusUnits']=(s.QuantityOnHand-s.OpenDemandUnits-s.ScenarioTargetUnits).clip(lower=0)
        s['IllustrativeExposureValue']=s.IllustrativeSurplusUnits*s.LastCostPrice
        s['AssumedAnnualHoldingRate']=.20
        s['IllustrativeAnnualCarryingCost']=s.IllustrativeExposureValue*s.AssumedAnnualHoldingRate
        s['SuggestedOrderUnits']=(np.ceil((s.ScenarioTargetUnits-s.QuantityOnHand+s.OpenDemandUnits-s.OpenPurchaseUnits).clip(lower=0)/s.QuantityPerOuter)*s.QuantityPerOuter)
        scenarios.append(s[['StockItemID','ServiceScenario','ZScore','ReviewDays','SafetyStockUnits','ScenarioTargetUnits','IllustrativeSurplusUnits','IllustrativeExposureValue','AssumedAnnualHoldingRate','IllustrativeAnnualCarryingCost','SuggestedOrderUnits']])
    scenario=pd.concat(scenarios,ignore_index=True)
    # All monthly history is flow-only. No synthetic historical stock is plotted.
    demand['Month']=demand.DemandDate.dt.to_period('M').astype(str)
    sales['Month']=sales.InvoiceDate.dt.to_period('M').astype(str)
    monthly=pd.concat([demand.groupby('Month').agg(DemandUnits=('Quantity','sum'),OpenUnits=('OpenUnits','sum')),sales.groupby('Month').agg(Revenue=('Revenue','sum'),GrossProfit=('GrossProfit','sum'),SoldUnits=('Quantity','sum'))],axis=1).reset_index()
    product=p.merge(data['Supplier'][['SupplierID','SupplierName']],on='SupplierID',validate='many_to_one').rename(columns={'SupplierName':'CurrentSupplierName'})
    product=product.merge(inventory[['StockItemID','ABC','XYZ']],on='StockItemID',validate='one_to_one')
    category_counts=data['ProductCategory'].groupby('StockItemID').size()
    check('Category bridge unique',not data['ProductCategory'].duplicated(['StockItemID','StockGroupID']).any(),{'links':len(data['ProductCategory']),'multi_category_skus':int((category_counts>1).sum())})
    supplier=pur.groupby('SupplierID').agg(PurchaseLines=('PurchaseOrderLineID','size'),EligibleLines=('CompletedEligible','sum'),OnTimeLines=('OnTimeCompleted','sum'),InFullLines=('InFullCompleted','sum'),OTIFProxyLines=('OTIFProxyCompleted','sum'),AvgActualLeadDays=('ActualLeadDays','mean'),AvgPromisedLeadDays=('PromisedLeadDays','mean'),ExpectedPurchaseValue=('ExpectedPurchaseValue','sum'),OrderedUnits=('OrderedUnits','sum'),ReceivedUnits=('ReceivedUnits','sum')).reset_index().merge(data['Supplier'][['SupplierID','SupplierName']],on='SupplierID')
    supplier['CompletedOnTimePct']=supplier.OnTimeLines/supplier.EligibleLines
    # Explicit checks catch accidental missing rows or multiplicative joins.
    check('Demand join preserves grain',len(demand)==len(ol) and demand.OrderLineID.is_unique,len(demand))
    check('Sales join preserves grain',len(sales)==len(il) and sales.InvoiceLineID.is_unique,len(sales))
    check('Purchase join preserves grain',len(pur)==len(pl) and pur.PurchaseOrderLineID.is_unique,len(pur))
    facts={
        'DimProduct':product[['StockItemID','StockItemName','CurrentSupplierName','LeadTimeDays','QuantityPerOuter','ABC','XYZ']],
        'DimSupplier':data['Supplier'], 'DimCategory':data['Category'], 'BridgeProductCategory':data['ProductCategory'],
        'FactDemand':demand[['OrderLineID','OrderID','RootOrderID','StockItemID','DemandDate','CurrentOrderDate','Quantity','PickedQuantity','OpenUnits','IsBackorderChild']],
        'FactSales':sales[['InvoiceLineID','InvoiceID','OrderID','StockItemID','InvoiceDate','Quantity','Revenue','GrossProfit','COGS']],
        'FactPurchase':pur[['PurchaseOrderLineID','PurchaseOrderID','SupplierID','StockItemID','OrderDate','ExpectedDeliveryDate','LastReceiptDate','OrderedUnits','ReceivedUnits','ExpectedPurchaseValue','ActualLeadDays','PromisedLeadDays','CompletedEligible','OnTimeCompleted','InFullCompleted','OTIFProxyCompleted','OpenOrderedUnits']],
        'FactInventory':inventory.drop(columns=['SupplierID']), 'FactScenario':scenario,
        'DimScenario':pd.DataFrame({'ServiceScenario':['90%','95%','99%']}),
        'FactMovement':mov[['StockItemTransactionID','StockItemID','TransactionTypeID','TransactionOccurredWhen','Quantity']].assign(TransactionDate=dates(mov.TransactionOccurredWhen).dt.normalize()).drop(columns='TransactionOccurredWhen'),
    }
    calendar=pd.DataFrame({'Date':pd.date_range(start,end)})
    calendar['Year']=calendar.Date.dt.year; calendar['MonthNumber']=calendar.Date.dt.month
    calendar['Month']=calendar.Date.dt.strftime('%Y-%m'); calendar['MonthLabel']=calendar.Date.dt.strftime('%b %Y')
    facts['DimDate']=calendar
    for name,df in facts.items():
        df.to_csv(out/(name+'.csv'),index=False,date_format='%Y-%m-%d',float_format='%.8f')
    monthly.to_csv(out/'MonthlySummary.csv',index=False)
    supplier.to_csv(out/'SupplierSummary.csv',index=False)
    receipt_rec.reset_index().to_csv(out/'ReceiptReconciliation.csv',index=False)
    pd.DataFrame(checks).to_csv(out/'QualityChecks.csv',index=False)
    top=inventory.nlargest(10,'InventoryValue')[['StockItemID','StockItemName','InventoryValue','CoverageDays90']].to_dict('records')
    metrics={
        'period_start':str(start.date()),'period_end':str(end.date()),'trailing_window_start':str(cal.min().date()),'source_export':str(source.resolve()),
        'sku_count':len(p),'above_target_skus':int((inv.QuantityOnHand>inv.TargetStockLevel).sum()),'inventory_units':int(inv.QuantityOnHand.sum()),'inventory_value':float(inventory.InventoryValue.sum()),
        'reference_excess_value':float(inventory.ReferenceExcessValue.sum()),'demand_units':int(demand.Quantity.sum()),'picked_units':int(demand.PickedQuantity.sum()),'open_demand_units':int(demand.OpenUnits.sum()),
        'raw_demand_lines':len(ol),'root_orders':len(set(roots.values())),'backorder_child_orders':len(parent),'backorder_child_units':int(demand.loc[demand.IsBackorderChild.eq(1),'Quantity'].sum()),'max_backorder_depth':max(depths.values()),
        'sales_revenue':float(sales.Revenue.sum()),'gross_profit':float(sales.GrossProfit.sum()),'gross_margin_pct':float(sales.GrossProfit.sum()/sales.Revenue.sum()),'sold_units':int(sales.Quantity.sum()),
        'purchase_lines':len(pur),'purchase_eligible_lines':int(pur.CompletedEligible.sum()),'open_purchase_lines':int((~pur.IsOrderLineFinalized).sum()),'late_completed_lines':int(((pur.CompletedEligible==1)&(pur.OnTimeCompleted==0)).sum()),
        'completed_otif_proxy':float(pur.OTIFProxyCompleted.sum()/pur.CompletedEligible.sum()),'purchase_expected_value':float(pur.ExpectedPurchaseValue.sum()),'actual_lead_mean':float(pur.ActualLeadDays.mean()),'lead_distribution':{str(k):int(v) for k,v in pur.ActualLeadDays.value_counts().sort_index().items()},
        'negative_implied_opening_skus':int((inventory.ImpliedOpeningUnits<0).sum()),'minimum_implied_opening':float(inventory.ImpliedOpeningUnits.min()),'receipt_reconciliation_mismatch_groups':int((~np.isclose(receipt_rec.Difference,0)).sum()),'receipt_reconciliation_difference':float(receipt_rec.Difference.sum()),
        'backlog_skus':int((inventory.OpenDemandUnits>0).sum()),'below_reorder_skus':int((inventory.QuantityOnHand<inventory.ReorderLevel).sum()),'open_purchase_units':float(inventory.OpenPurchaseUnits.sum()),'backlog_stock_units':float(inventory.loc[inventory.OpenDemandUnits>0,'QuantityOnHand'].sum()),'top_two_inventory_share':float(inventory.nlargest(2,'InventoryValue').InventoryValue.sum()/inventory.InventoryValue.sum()),
        'median_coverage_days':float(inventory.CoverageDays90.median()),'coverage_over_365_skus':int((inventory.CoverageDays90>365).sum()),'category_links':len(data['ProductCategory']),'multi_category_skus':int((category_counts>1).sum()),
        'abc_counts':inventory.ABC.value_counts().to_dict(),'xyz_counts':inventory.XYZ.value_counts().to_dict(),'top_inventory':top,
        'scenario_summaries':scenario.groupby('ServiceScenario')[['ScenarioTargetUnits','IllustrativeExposureValue','IllustrativeAnnualCarryingCost','SuggestedOrderUnits']].sum().reset_index().to_dict('records'),
        'quality_errors':[c for c in checks if c['Severity']=='error' and c['Status']!='PASS'],
        'limitations':[c for c in checks if c['Severity']=='limitation' and c['Status']!='PASS']
    }
    (out/'metrics.json').write_text(json.dumps(metrics,ensure_ascii=False,indent=2),encoding='utf-8')
    (out/'table_manifest.json').write_text(json.dumps({n:{'rows':len(d),'columns':{c:str(t) for c,t in d.dtypes.items()}} for n,d in facts.items()},indent=2),encoding='utf-8')
    print(json.dumps(metrics,ensure_ascii=False,indent=2))
    assert not metrics['quality_errors'],'Critical reconciliation failure; inspect QualityChecks.csv'

if __name__=='__main__':
    parser=argparse.ArgumentParser(); parser.add_argument('--source',type=Path,default=ROOT/'data_exports'/'20261203_082548')
    build(parser.parse_args().source)
