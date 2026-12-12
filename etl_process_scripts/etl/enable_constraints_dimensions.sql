USE LaundryDW;
GO

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Client_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Client'))
    ALTER INDEX IX_Dim_Client_BK ON dbo.Dim_Client REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Employee_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Employee'))
    ALTER INDEX IX_Dim_Employee_BK ON dbo.Dim_Employee REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Employee_Mgr' AND object_id = OBJECT_ID(N'dbo.Dim_Employee'))
    ALTER INDEX IX_Dim_Employee_Mgr ON dbo.Dim_Employee REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Service_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Service'))
    ALTER INDEX IX_Dim_Service_BK ON dbo.Dim_Service REBUILD;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Machine_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Machine'))
    ALTER INDEX IX_Dim_Machine_BK ON dbo.Dim_Machine REBUILD;

IF EXISTS (
    SELECT 1 FROM sys.foreign_keys
    WHERE name = N'FK_Dim_Employee_Manager' AND parent_object_id = OBJECT_ID(N'dbo.Dim_Employee')
)
BEGIN
    ALTER TABLE dbo.Dim_Employee WITH CHECK CHECK CONSTRAINT FK_Dim_Employee_Manager;
END
GO