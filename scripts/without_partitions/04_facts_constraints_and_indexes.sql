USE LaundryDW;
GO

-- =========================================================
-- SECTION 1: CREATE FACT PK, FKs & CLUSTERED COLUMNSTORE INDEX
-- =========================================================

-- Clustered Columnstore Index 
CREATE CLUSTERED COLUMNSTORE INDEX CCI_Fact_Washing_Operations
    ON dbo.Fact_Washing_Operations;
GO

-- Degenerate Dimension Primary Key 
ALTER TABLE dbo.Fact_Washing_Operations
    ADD CONSTRAINT PK_Fact_Washing_Operations PRIMARY KEY NONCLUSTERED (OrderLine_DD_PK);
GO

-- Foreign Keys to all 6 Dimension Tables
ALTER TABLE dbo.Fact_Washing_Operations
    ADD CONSTRAINT FK_Fact_IntakeDate FOREIGN KEY (IntakeDate_SK) REFERENCES dbo.Dim_Date (Date_SK),
        CONSTRAINT FK_Fact_IntakeTime FOREIGN KEY (IntakeTime_SK) REFERENCES dbo.Dim_Time (Time_SK),
        CONSTRAINT FK_Fact_Client     FOREIGN KEY (Client_SK)     REFERENCES dbo.Dim_Client (Client_SK),
        CONSTRAINT FK_Fact_Employee   FOREIGN KEY (Employee_SK)   REFERENCES dbo.Dim_Employee (Employee_SK),
        CONSTRAINT FK_Fact_Service    FOREIGN KEY (Service_SK)    REFERENCES dbo.Dim_Service (Service_SK),
        CONSTRAINT FK_Fact_Machine    FOREIGN KEY (Machine_SK)    REFERENCES dbo.Dim_Machine (Machine_SK);
GO

/* =========================================================
-- SECTION 2: DISABLE CONSTRAINTS/INDEXES (BEFORE INCREMENTAL ETL ONLY)
-- =========================================================
ALTER TABLE dbo.Fact_Washing_Operations NOCHECK CONSTRAINT ALL;
*/

/* =========================================================
-- SECTION 3: REBUILD & RE-ENABLE (AFTER INCREMENTAL ETL ONLY)
-- =========================================================
ALTER INDEX CCI_Fact_Washing_Operations ON dbo.Fact_Washing_Operations REBUILD;
ALTER TABLE dbo.Fact_Washing_Operations WITH CHECK CHECK CONSTRAINT ALL;
*/