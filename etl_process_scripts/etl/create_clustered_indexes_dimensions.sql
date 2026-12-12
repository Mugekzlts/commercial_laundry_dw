USE LaundryDW;
GO

IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'PK_Dim_Client')
    ALTER TABLE dbo.Dim_Client ADD CONSTRAINT PK_Dim_Client PRIMARY KEY CLUSTERED (Client_SK);

IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'PK_Dim_Employee')
    ALTER TABLE dbo.Dim_Employee ADD CONSTRAINT PK_Dim_Employee PRIMARY KEY CLUSTERED (Employee_SK);

IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'PK_Dim_Service')
    ALTER TABLE dbo.Dim_Service ADD CONSTRAINT PK_Dim_Service PRIMARY KEY CLUSTERED (Service_SK);

IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'PK_Dim_Machine')
    ALTER TABLE dbo.Dim_Machine ADD CONSTRAINT PK_Dim_Machine PRIMARY KEY CLUSTERED (Machine_SK);

IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'PK_Dim_Date')
    ALTER TABLE dbo.Dim_Date ADD CONSTRAINT PK_Dim_Date PRIMARY KEY CLUSTERED (Date_SK);

IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'PK_Dim_Time')
    ALTER TABLE dbo.Dim_Time ADD CONSTRAINT PK_Dim_Time PRIMARY KEY CLUSTERED (Time_SK);
GO