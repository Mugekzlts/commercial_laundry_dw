USE LaundryDW;
GO

BULK INSERT dbo.Dim_Client
FROM '/dw_data/bulk/dim_client.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a');
GO

BULK INSERT dbo.Dim_Employee
FROM '/dw_data/bulk/dim_employee.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a');
GO

BULK INSERT dbo.Dim_Service
FROM '/dw_data/bulk/dim_service.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a');
GO

BULK INSERT dbo.Dim_Machine
FROM '/dw_data/bulk/dim_machine.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a');
GO

BULK INSERT dbo.Dim_Date
FROM '/dw_data/bulk/dim_date.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a');
GO

BULK INSERT dbo.Dim_Time
FROM '/dw_data/bulk/dim_time.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a');
GO

BULK INSERT dbo.Fact_Washing_Operations
FROM '/dw_data/bulk/fact_washing_operations.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a');
GO

-- Row count verification
SELECT 'Dim_Client' AS TableName, COUNT(*) AS RowCnt FROM dbo.Dim_Client
UNION ALL SELECT 'Dim_Employee', COUNT(*) FROM dbo.Dim_Employee
UNION ALL SELECT 'Dim_Service', COUNT(*) FROM dbo.Dim_Service
UNION ALL SELECT 'Dim_Machine', COUNT(*) FROM dbo.Dim_Machine
UNION ALL SELECT 'Dim_Date', COUNT(*) FROM dbo.Dim_Date
UNION ALL SELECT 'Dim_Time', COUNT(*) FROM dbo.Dim_Time
UNION ALL SELECT 'Fact_Washing_Operations', COUNT(*) FROM dbo.Fact_Washing_Operations;
GO

-- Partition distribution verification
SELECT
    $PARTITION.PF_IntakeDate_Monthly(IntakeDate_SK) AS PartitionNumber,
    MIN(IntakeDate_SK) AS MinDateSK,
    MAX(IntakeDate_SK) AS MaxDateSK,
    COUNT(*) AS RowCnt
FROM dbo.Fact_Washing_Operations
GROUP BY $PARTITION.PF_IntakeDate_Monthly(IntakeDate_SK)
ORDER BY PartitionNumber;
GO