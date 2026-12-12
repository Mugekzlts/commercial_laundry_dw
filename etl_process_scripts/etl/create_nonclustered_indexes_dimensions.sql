USE LaundryDW;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Client_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Client'))
    CREATE NONCLUSTERED INDEX IX_Dim_Client_BK ON dbo.Dim_Client (CustomerID, IsCurrent);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Employee_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Employee'))
    CREATE NONCLUSTERED INDEX IX_Dim_Employee_BK ON dbo.Dim_Employee (EmployeeID, IsCurrent);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Employee_Mgr' AND object_id = OBJECT_ID(N'dbo.Dim_Employee'))
    CREATE NONCLUSTERED INDEX IX_Dim_Employee_Mgr ON dbo.Dim_Employee (Manager_SK);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Service_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Service'))
    CREATE NONCLUSTERED INDEX IX_Dim_Service_BK ON dbo.Dim_Service (ServiceID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Machine_BK' AND object_id = OBJECT_ID(N'dbo.Dim_Machine'))
    CREATE NONCLUSTERED INDEX IX_Dim_Machine_BK ON dbo.Dim_Machine (MachineID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dim_Date_FullDate' AND object_id = OBJECT_ID(N'dbo.Dim_Date'))
    CREATE NONCLUSTERED INDEX IX_Dim_Date_FullDate ON dbo.Dim_Date (FullDate);
GO