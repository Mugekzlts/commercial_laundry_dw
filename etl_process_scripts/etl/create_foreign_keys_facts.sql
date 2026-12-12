USE LaundryDW;
GO

IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'PK_Fact_Washing_Operations')
BEGIN
    IF EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_IntakeDate_Monthly')
    BEGIN
        ALTER TABLE dbo.Fact_Washing_Operations
            ADD CONSTRAINT PK_Fact_Washing_Operations
            PRIMARY KEY NONCLUSTERED (OrderLine_DD_PK, IntakeDate_SK)
            ON PS_IntakeDate_Monthly (IntakeDate_SK);
    END
    ELSE
    BEGIN
        ALTER TABLE dbo.Fact_Washing_Operations
            ADD CONSTRAINT PK_Fact_Washing_Operations
            PRIMARY KEY NONCLUSTERED (OrderLine_DD_PK);
    END
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_IntakeDate')
BEGIN
    ALTER TABLE dbo.Fact_Washing_Operations
        ADD CONSTRAINT FK_Fact_IntakeDate
        FOREIGN KEY (IntakeDate_SK) REFERENCES dbo.Dim_Date (Date_SK);
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_IntakeTime')
BEGIN
    ALTER TABLE dbo.Fact_Washing_Operations
        ADD CONSTRAINT FK_Fact_IntakeTime
        FOREIGN KEY (IntakeTime_SK) REFERENCES dbo.Dim_Time (Time_SK);
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_Client')
BEGIN
    ALTER TABLE dbo.Fact_Washing_Operations
        ADD CONSTRAINT FK_Fact_Client
        FOREIGN KEY (Client_SK) REFERENCES dbo.Dim_Client (Client_SK);
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_Employee')
BEGIN
    ALTER TABLE dbo.Fact_Washing_Operations
        ADD CONSTRAINT FK_Fact_Employee
        FOREIGN KEY (Employee_SK) REFERENCES dbo.Dim_Employee (Employee_SK);
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_Service')
BEGIN
    ALTER TABLE dbo.Fact_Washing_Operations
        ADD CONSTRAINT FK_Fact_Service
        FOREIGN KEY (Service_SK) REFERENCES dbo.Dim_Service (Service_SK);
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Fact_Machine')
BEGIN
    ALTER TABLE dbo.Fact_Washing_Operations
        ADD CONSTRAINT FK_Fact_Machine
        FOREIGN KEY (Machine_SK) REFERENCES dbo.Dim_Machine (Machine_SK);
END
GO