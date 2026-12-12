USE LaundryDW;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.foreign_keys
    WHERE name = N'FK_Dim_Employee_Manager' AND parent_object_id = OBJECT_ID(N'dbo.Dim_Employee')
)
BEGIN
    ALTER TABLE dbo.Dim_Employee
        ADD CONSTRAINT FK_Dim_Employee_Manager
        FOREIGN KEY (Manager_SK) REFERENCES dbo.Dim_Employee (Employee_SK);
END
GO