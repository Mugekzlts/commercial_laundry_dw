USE LaundryDW;
GO

-- 1. Compress delta rowgroups in Clustered Columnstore Index
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'CCI_Fact_Washing_Operations' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
BEGIN
    ALTER INDEX CCI_Fact_Washing_Operations
        ON dbo.Fact_Washing_Operations
        REORGANIZE WITH (COMPRESS_ALL_ROW_GROUPS = ON);
END

-- 2. Rebuild Non-Clustered Indexes on Fact Foreign Keys
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_IntakeDate' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_IntakeDate ON dbo.Fact_Washing_Operations REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_IntakeTime' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_IntakeTime ON dbo.Fact_Washing_Operations REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Client' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Client ON dbo.Fact_Washing_Operations REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Employee' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Employee ON dbo.Fact_Washing_Operations REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Service' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Service ON dbo.Fact_Washing_Operations REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Machine' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Machine ON dbo.Fact_Washing_Operations REBUILD;

-- 3. Re-enable and validate all Foreign Key & Check constraints
ALTER TABLE dbo.Fact_Washing_Operations WITH CHECK CHECK CONSTRAINT ALL;
GO