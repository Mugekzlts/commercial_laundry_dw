USE LaundryDW;
GO

ALTER TABLE dbo.Fact_Washing_Operations NOCHECK CONSTRAINT ALL;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_IntakeDate' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_IntakeDate ON dbo.Fact_Washing_Operations DISABLE;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_IntakeTime' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_IntakeTime ON dbo.Fact_Washing_Operations DISABLE;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Client' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Client ON dbo.Fact_Washing_Operations DISABLE;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Employee' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Employee ON dbo.Fact_Washing_Operations DISABLE;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Service' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Service ON dbo.Fact_Washing_Operations DISABLE;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Fact_Machine' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations'))
    ALTER INDEX IX_Fact_Machine ON dbo.Fact_Washing_Operations DISABLE;
GO