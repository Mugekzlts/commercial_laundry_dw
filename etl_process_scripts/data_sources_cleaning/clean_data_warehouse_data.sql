USE LaundryDW;
GO

-- 1. Drop temporary / control tables if present
DROP TABLE IF EXISTS dbo.stg_Client;
DROP TABLE IF EXISTS dbo.stg_Employee;
DROP TABLE IF EXISTS dbo.stg_ServiceType;
DROP TABLE IF EXISTS dbo.stg_LaundryOrder;
DROP TABLE IF EXISTS dbo.stg_OrderLine;
DROP TABLE IF EXISTS dbo.stg_MaintenanceLog;
DROP TABLE IF EXISTS dbo.etl_Control;
DROP TABLE IF EXISTS dbo.FLAT_TABLE;
GO

-- 2. Drop Fact Foreign Keys & Primary Key
IF OBJECT_ID('dbo.Fact_Washing_Operations', 'U') IS NOT NULL
BEGIN
    ALTER TABLE dbo.Fact_Washing_Operations DROP CONSTRAINT IF EXISTS FK_Fact_IntakeDate;
    ALTER TABLE dbo.Fact_Washing_Operations DROP CONSTRAINT IF EXISTS FK_Fact_IntakeTime;
    ALTER TABLE dbo.Fact_Washing_Operations DROP CONSTRAINT IF EXISTS FK_Fact_Client;
    ALTER TABLE dbo.Fact_Washing_Operations DROP CONSTRAINT IF EXISTS FK_Fact_Employee;
    ALTER TABLE dbo.Fact_Washing_Operations DROP CONSTRAINT IF EXISTS FK_Fact_Service;
    ALTER TABLE dbo.Fact_Washing_Operations DROP CONSTRAINT IF EXISTS FK_Fact_Machine;
    ALTER TABLE dbo.Fact_Washing_Operations DROP CONSTRAINT IF EXISTS PK_Fact_Washing_Operations;

    DROP INDEX IF EXISTS IX_Fact_IntakeDate ON dbo.Fact_Washing_Operations;
    DROP INDEX IF EXISTS IX_Fact_IntakeTime ON dbo.Fact_Washing_Operations;
    DROP INDEX IF EXISTS IX_Fact_Client ON dbo.Fact_Washing_Operations;
    DROP INDEX IF EXISTS IX_Fact_Employee ON dbo.Fact_Washing_Operations;
    DROP INDEX IF EXISTS IX_Fact_Service ON dbo.Fact_Washing_Operations;
    DROP INDEX IF EXISTS IX_Fact_Machine ON dbo.Fact_Washing_Operations;
    DROP INDEX IF EXISTS CCI_Fact_Washing_Operations ON dbo.Fact_Washing_Operations;

    TRUNCATE TABLE dbo.Fact_Washing_Operations;
END
GO

-- 3. Drop Dimension Constraints & Indexes, then clear data
IF OBJECT_ID('dbo.Dim_Employee', 'U') IS NOT NULL
BEGIN
    ALTER TABLE dbo.Dim_Employee DROP CONSTRAINT IF EXISTS FK_Dim_Employee_Manager;
    DROP INDEX IF EXISTS IX_Dim_Employee_BK ON dbo.Dim_Employee;
    DROP INDEX IF EXISTS IX_Dim_Employee_Mgr ON dbo.Dim_Employee;
    ALTER TABLE dbo.Dim_Employee DROP CONSTRAINT IF EXISTS PK_Dim_Employee;
    TRUNCATE TABLE dbo.Dim_Employee;
END

IF OBJECT_ID('dbo.Dim_Client', 'U') IS NOT NULL
BEGIN
    DROP INDEX IF EXISTS IX_Dim_Client_BK ON dbo.Dim_Client;
    ALTER TABLE dbo.Dim_Client DROP CONSTRAINT IF EXISTS PK_Dim_Client;
    TRUNCATE TABLE dbo.Dim_Client;
END

IF OBJECT_ID('dbo.Dim_Service', 'U') IS NOT NULL
BEGIN
    DROP INDEX IF EXISTS IX_Dim_Service_BK ON dbo.Dim_Service;
    ALTER TABLE dbo.Dim_Service DROP CONSTRAINT IF EXISTS PK_Dim_Service;
    TRUNCATE TABLE dbo.Dim_Service;
END

IF OBJECT_ID('dbo.Dim_Machine', 'U') IS NOT NULL
BEGIN
    DROP INDEX IF EXISTS IX_Dim_Machine_BK ON dbo.Dim_Machine;
    ALTER TABLE dbo.Dim_Machine DROP CONSTRAINT IF EXISTS PK_Dim_Machine;
    TRUNCATE TABLE dbo.Dim_Machine;
END

IF OBJECT_ID('dbo.Dim_Date', 'U') IS NOT NULL
BEGIN
    DROP INDEX IF EXISTS IX_Dim_Date_FullDate ON dbo.Dim_Date;
    ALTER TABLE dbo.Dim_Date DROP CONSTRAINT IF EXISTS PK_Dim_Date;
    TRUNCATE TABLE dbo.Dim_Date;
END

IF OBJECT_ID('dbo.Dim_Time', 'U') IS NOT NULL
BEGIN
    ALTER TABLE dbo.Dim_Time DROP CONSTRAINT IF EXISTS PK_Dim_Time;
    TRUNCATE TABLE dbo.Dim_Time;
END
GO