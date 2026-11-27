USE LaundryDW;
GO

-- Partition-aligned Clustered Columnstore Index (must be created before bulk load)
CREATE CLUSTERED COLUMNSTORE INDEX CCI_Fact_Washing_Operations
    ON dbo.Fact_Washing_Operations
    ON PS_IntakeDate_Monthly (IntakeDate_SK);
GO