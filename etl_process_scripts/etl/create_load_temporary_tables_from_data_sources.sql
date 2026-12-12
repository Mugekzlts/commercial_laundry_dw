USE LaundryDW;
GO

IF OBJECT_ID('dbo.etl_Control', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.etl_Control (
        ParamName  VARCHAR(50)  NOT NULL PRIMARY KEY,
        ParamValue VARCHAR(100) NOT NULL
    );
END
GO

DROP TABLE IF EXISTS dbo.stg_Client;
DROP TABLE IF EXISTS dbo.stg_Employee;
DROP TABLE IF EXISTS dbo.stg_ServiceType;
DROP TABLE IF EXISTS dbo.stg_LaundryOrder;
DROP TABLE IF EXISTS dbo.stg_OrderLine;
DROP TABLE IF EXISTS dbo.stg_MaintenanceLog;
GO

SELECT CustomerID, Name, IndustrySector, BillingType, SLA_Hours
INTO dbo.stg_Client
FROM LaundryMaster.dbo.CLIENT;

SELECT EmployeeID, FirstName, LastName, Role, ManagerID
INTO dbo.stg_Employee
FROM LaundryMaster.dbo.EMPLOYEE;

SELECT ServiceID, ServiceName, Category, StandardDurationMinutes, TemperatureSetting
INTO dbo.stg_ServiceType
FROM LaundryMaster.dbo.SERVICE_TYPE;

SELECT OrderNumber, FK_Customer, FK_Employee, IntakeTimestamp, PromisedDelivery, ActualCompletion, OverallStatus, PaymentMethod
INTO dbo.stg_LaundryOrder
FROM LaundryMaster.dbo.LAUNDRY_ORDER;

SELECT FK_OrderNumber, FK_ServiceID, MachineID, WeightProcessedKg, CycleDurationMinutes, RewashWeightKg, InspectionStatus
INTO dbo.stg_OrderLine
FROM LaundryMaster.dbo.ORDER_LINE;

CREATE TABLE dbo.stg_MaintenanceLog (
    LogID              INT            NOT NULL,
    MachineID          VARCHAR(20)    NOT NULL,
    DowntimeTimestamp  DATETIME2(0)   NOT NULL,
    LostHours          DECIMAL(5, 2)  NOT NULL,
    FailureReason      VARCHAR(100)   NOT NULL
);
GO