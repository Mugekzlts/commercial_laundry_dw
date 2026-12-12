USE LaundryDW;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'CCI_Fact_Washing_Operations' AND object_id = OBJECT_ID(N'dbo.Fact_Washing_Operations')
)
BEGIN
    IF EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_IntakeDate_Monthly')
    BEGIN
        CREATE CLUSTERED COLUMNSTORE INDEX CCI_Fact_Washing_Operations
            ON dbo.Fact_Washing_Operations
            ON PS_IntakeDate_Monthly (IntakeDate_SK);
    END
    ELSE
    BEGIN
        CREATE CLUSTERED COLUMNSTORE INDEX CCI_Fact_Washing_Operations
            ON dbo.Fact_Washing_Operations;
    END
END
GO