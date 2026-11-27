USE LaundryDW;
GO

-- =========================================================
-- SECTION 1: CREATE PRIMARY KEYS, SELF-FK & INDEXES (INITIAL SETUP)
-- =========================================================

ALTER TABLE dbo.Dim_Client   ADD CONSTRAINT PK_Dim_Client   PRIMARY KEY CLUSTERED (Client_SK);
ALTER TABLE dbo.Dim_Employee ADD CONSTRAINT PK_Dim_Employee PRIMARY KEY CLUSTERED (Employee_SK);
ALTER TABLE dbo.Dim_Service  ADD CONSTRAINT PK_Dim_Service  PRIMARY KEY CLUSTERED (Service_SK);
ALTER TABLE dbo.Dim_Machine  ADD CONSTRAINT PK_Dim_Machine  PRIMARY KEY CLUSTERED (Machine_SK);
ALTER TABLE dbo.Dim_Date     ADD CONSTRAINT PK_Dim_Date     PRIMARY KEY CLUSTERED (Date_SK);
ALTER TABLE dbo.Dim_Time     ADD CONSTRAINT PK_Dim_Time     PRIMARY KEY CLUSTERED (Time_SK);
GO

-- Recursive Hierarchy Self-Referencing Foreign Key (+3 point)
ALTER TABLE dbo.Dim_Employee
    ADD CONSTRAINT FK_Dim_Employee_Manager
    FOREIGN KEY (Manager_SK) REFERENCES dbo.Dim_Employee (Employee_SK);
GO

-- Business Key & SCD2 Lookup Nonclustered Indexes
CREATE NONCLUSTERED INDEX IX_Dim_Client_BK     ON dbo.Dim_Client (CustomerID, IsCurrent);
CREATE NONCLUSTERED INDEX IX_Dim_Employee_BK   ON dbo.Dim_Employee (EmployeeID, IsCurrent);
CREATE NONCLUSTERED INDEX IX_Dim_Employee_Mgr  ON dbo.Dim_Employee (Manager_SK);
CREATE NONCLUSTERED INDEX IX_Dim_Service_BK    ON dbo.Dim_Service (ServiceID);
CREATE NONCLUSTERED INDEX IX_Dim_Machine_BK    ON dbo.Dim_Machine (MachineID);
CREATE NONCLUSTERED INDEX IX_Dim_Date_FullDate ON dbo.Dim_Date (FullDate);
GO

/* =========================================================
-- SECTION 2: DISABLE CONSTRAINTS/INDEXES (BEFORE INCREMENTAL ETL ONLY)
-- =========================================================
ALTER TABLE dbo.Dim_Employee NOCHECK CONSTRAINT FK_Dim_Employee_Manager;
ALTER INDEX IX_Dim_Client_BK ON dbo.Dim_Client DISABLE;
ALTER INDEX IX_Dim_Employee_BK ON dbo.Dim_Employee DISABLE;
*/

/* =========================================================
-- SECTION 3: REBUILD & RE-ENABLE (AFTER INCREMENTAL ETL ONLY)
-- =========================================================
ALTER INDEX IX_Dim_Client_BK ON dbo.Dim_Client REBUILD;
ALTER INDEX IX_Dim_Employee_BK ON dbo.Dim_Employee REBUILD;
ALTER TABLE dbo.Dim_Employee WITH CHECK CHECK CONSTRAINT FK_Dim_Employee_Manager;
*/