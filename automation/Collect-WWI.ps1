param(
    [string]$Server = 'localhost',
    [string]$Database = 'WideWorldImporters',
    [string]$OutputRoot = (Join-Path (Split-Path $PSScriptRoot -Parent) 'data_exports')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# Read-only extraction. No database objects or business rows are changed.
# Execute from your normal Windows PowerShell session to use your own SQL login.
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$destination = Join-Path $OutputRoot $stamp
New-Item -ItemType Directory -Path $destination -Force | Out-Null
$connection = New-Object System.Data.SqlClient.SqlConnection
$builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$builder['Data Source'] = $Server
$builder['Initial Catalog'] = $Database
$builder['Integrated Security'] = $true
$builder['Encrypt'] = $true
$builder['TrustServerCertificate'] = $true # Local development SQL certificate only.
$builder['Connect Timeout'] = 15
$builder['Application Name'] = 'WWI Portfolio Read-Only Collector'
$connection.ConnectionString = $builder.ConnectionString
$queries = [ordered]@{
    Product = 'SELECT StockItemID,StockItemName,SupplierID,LeadTimeDays,QuantityPerOuter,UnitPackageID,OuterPackageID,UnitPrice,RecommendedRetailPrice,IsChillerStock,ValidFrom,ValidTo FROM Warehouse.StockItems'
    ProductHistory = 'SELECT StockItemID,SupplierID,LeadTimeDays,QuantityPerOuter,UnitPrice,ValidFrom,ValidTo FROM Warehouse.StockItems FOR SYSTEM_TIME ALL'
    Supplier = 'SELECT s.SupplierID,s.SupplierName,c.SupplierCategoryName,s.PaymentDays FROM Purchasing.Suppliers s LEFT JOIN Purchasing.SupplierCategories c ON c.SupplierCategoryID=s.SupplierCategoryID'
    Inventory = 'SELECT StockItemID,QuantityOnHand,LastCostPrice,ReorderLevel,TargetStockLevel,BinLocation,LastStocktakeQuantity,LastEditedWhen FROM Warehouse.StockItemHoldings'
    PurchaseHeader = 'SELECT PurchaseOrderID,SupplierID,OrderDate,ExpectedDeliveryDate,IsOrderFinalized,LastEditedWhen FROM Purchasing.PurchaseOrders'
    PurchaseLine = 'SELECT PurchaseOrderLineID,PurchaseOrderID,StockItemID,OrderedOuters,ReceivedOuters,PackageTypeID,ExpectedUnitPricePerOuter,LastReceiptDate,IsOrderLineFinalized,LastEditedWhen FROM Purchasing.PurchaseOrderLines'
    DemandHeader = 'SELECT OrderID,CustomerID,OrderDate,ExpectedDeliveryDate,PickingCompletedWhen,BackorderOrderID,LastEditedWhen FROM Sales.Orders'
    DemandLine = 'SELECT OrderLineID,OrderID,StockItemID,Quantity,PickedQuantity,UnitPrice,PickingCompletedWhen,LastEditedWhen FROM Sales.OrderLines'
    InvoiceHeader = 'SELECT InvoiceID,OrderID,CustomerID,InvoiceDate,IsCreditNote,ReturnedDeliveryData,ConfirmedDeliveryTime,LastEditedWhen FROM Sales.Invoices'
    InvoiceLine = 'SELECT InvoiceLineID,InvoiceID,StockItemID,Quantity,UnitPrice,TaxRate,TaxAmount,ExtendedPrice,LineProfit,LastEditedWhen FROM Sales.InvoiceLines'
    Movement = 'SELECT StockItemTransactionID,StockItemID,TransactionTypeID,TransactionOccurredWhen,Quantity,CustomerID,SupplierID,InvoiceID,PurchaseOrderID,LastEditedWhen FROM Warehouse.StockItemTransactions'
    TransactionType = 'SELECT TransactionTypeID,TransactionTypeName FROM Application.TransactionTypes'
    Category = 'SELECT StockGroupID,StockGroupName FROM Warehouse.StockGroups'
    ProductCategory = 'SELECT StockItemID,StockGroupID FROM Warehouse.StockItemStockGroups'
    Package = 'SELECT PackageTypeID,PackageTypeName FROM Warehouse.PackageTypes'
    SourceSchema = 'SELECT TABLE_SCHEMA,TABLE_NAME,COLUMN_NAME,DATA_TYPE,IS_NULLABLE FROM INFORMATION_SCHEMA.COLUMNS ORDER BY TABLE_SCHEMA,TABLE_NAME,ORDINAL_POSITION'
    SourceLogic = "SELECT SCHEMA_NAME(o.schema_id) AS SchemaName,o.name AS ObjectName,m.definition FROM sys.sql_modules m JOIN sys.objects o ON o.object_id=m.object_id WHERE o.name LIKE '%Backorder%' OR o.name LIKE '%Pick%' OR o.name LIKE '%Receive%' OR o.name LIKE '%Invoice%' OR o.name LIKE '%Stocktake%'"
    SnapshotMetadata = 'SELECT DB_NAME() AS DatabaseName,@@VERSION AS SQLVersion,SYSUTCDATETIME() AS ExtractionUTC,MAX(TransactionOccurredWhen) AS LastMovement FROM Warehouse.StockItemTransactions'
}
$records = @()
$transaction = $null
try {
    $connection.Open()
    $check = $connection.CreateCommand()
    $check.CommandText = 'SELECT snapshot_isolation_state FROM sys.databases WHERE database_id=DB_ID()'
    $snapshotEnabled = ([int]$check.ExecuteScalar() -eq 1)
    $check.Dispose()
    $isolation = 'SNAPSHOT'
    if ($snapshotEnabled) {
        $transaction = $connection.BeginTransaction([System.Data.IsolationLevel]::Snapshot)
    } else {
        $isolation = 'SERIALIZABLE_WITH_SHARED_TABLE_LOCKS'
        Write-Host 'Snapshot isolation unavailable. Using a read-only transaction with temporary shared table locks.'
        $transaction = $connection.BeginTransaction([System.Data.IsolationLevel]::Serializable)
        $sourceTables = @('Warehouse.StockItems','Purchasing.Suppliers','Purchasing.SupplierCategories','Warehouse.StockItemHoldings','Purchasing.PurchaseOrders','Purchasing.PurchaseOrderLines','Sales.Orders','Sales.OrderLines','Sales.Invoices','Sales.InvoiceLines','Warehouse.StockItemTransactions','Application.TransactionTypes','Warehouse.StockGroups','Warehouse.StockItemStockGroups','Warehouse.PackageTypes')
        $historyCommand = $connection.CreateCommand()
        $historyCommand.Transaction = $transaction
        $historyCommand.CommandText = "SELECT QUOTENAME(OBJECT_SCHEMA_NAME(history_table_id))+'.'+QUOTENAME(OBJECT_NAME(history_table_id)) FROM sys.tables WHERE object_id=OBJECT_ID('Warehouse.StockItems') AND history_table_id<>0"
        $historyTable = $historyCommand.ExecuteScalar()
        $historyCommand.Dispose()
        if ($historyTable -and $historyTable -isnot [DBNull]) { $sourceTables += [string]$historyTable }
        foreach ($sourceTable in ($sourceTables | Sort-Object -Unique)) {
            $lockCommand = $connection.CreateCommand()
            $lockCommand.Transaction = $transaction
            $lockCommand.CommandTimeout = 30
            $lockCommand.CommandText = 'SET LOCK_TIMEOUT 15000; SELECT COUNT_BIG(*) FROM ' + $sourceTable + ' WITH (TABLOCK,HOLDLOCK)'
            [void]$lockCommand.ExecuteScalar()
            $lockCommand.Dispose()
        }
    }
    foreach ($entry in $queries.GetEnumerator()) {
        Write-Host ('Exporting ' + $entry.Key)
        $command = $connection.CreateCommand()
        $command.Transaction = $transaction
        $command.CommandTimeout = 300
        $command.CommandText = $entry.Value
        $reader = $command.ExecuteReader()
        $path = Join-Path $destination ($entry.Key + '.csv')
        $writer = New-Object System.IO.StreamWriter($path,$false,(New-Object System.Text.UTF8Encoding($true)))
        $count = 0
        try {
            $headers = for ($i=0; $i -lt $reader.FieldCount; $i++) { '"' + $reader.GetName($i).Replace('"','""') + '"' }
            $writer.WriteLine(($headers -join ','))
            while ($reader.Read()) {
                $values = for ($i=0; $i -lt $reader.FieldCount; $i++) {
                    if ($reader.IsDBNull($i)) { '' }
                    else {
                        $value = $reader.GetValue($i)
                        if ($value -is [datetime]) { $value = $value.ToString('yyyy-MM-ddTHH:mm:ss.fffffff',[cultureinfo]::InvariantCulture) }
                        elseif ($value -is [System.IFormattable]) { $value = $value.ToString($null,[cultureinfo]::InvariantCulture) }
                        '"' + ([string]$value).Replace('"','""') + '"'
                    }
                }
                $writer.WriteLine(($values -join ','))
                $count++
            }
        } finally { $writer.Dispose(); $reader.Dispose(); $command.Dispose() }
        $records += [pscustomobject]@{Table=$entry.Key;Rows=$count;File=[IO.Path]::GetFileName($path);SHA256=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash;Query=$entry.Value}
    }
    $transaction.Commit()
    $manifest = [ordered]@{Status='COMPLETE';Server=$Server;Database=$Database;CollectedUTC=[datetime]::UtcNow.ToString('o');Isolation=$isolation;NullEncoding='unquoted empty field; empty strings quoted';Tables=$records}
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $destination 'manifest.json') -Encoding UTF8
    Write-Host ('SUCCESS: ' + $destination) -ForegroundColor Green
} catch {
    if ($transaction) { try { $transaction.Rollback() } catch {} }
    $_.ToString() | Set-Content -LiteralPath (Join-Path $destination 'FAILED.txt') -Encoding UTF8
    Write-Host ('FAILED. Diagnostic: ' + (Join-Path $destination 'FAILED.txt')) -ForegroundColor Red
    throw
} finally {
    if ($transaction) { $transaction.Dispose() }
    $connection.Dispose()
}
