USE LaundryDW;
GO

IF DB_ID(N'LaundryMaster') IS NULL
BEGIN
    RAISERROR('Source database LaundryMaster does not exist. Run 01_load_data_into_data_sources.py first.', 16, 1);
END
GO