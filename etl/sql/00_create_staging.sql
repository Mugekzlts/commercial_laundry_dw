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

CREATE TABLE dbo.stg_Client (
    CustomerID      INT           NOT NULL,
    Name            VARCHAR(100)  NOT NULL,
    IndustrySector  VARCHAR(50)   NOT NULL,
    BillingType     VARCHAR(30)   NOT NULL,
    SLA_Hours       INT           NOT NULL
);

CREATE TABLE dbo.stg_Employee (
    EmployeeID      INT           NOT NULL,
    FirstName       VARCHAR(50)   NOT NULL,
    LastName        VARCHAR(50)   NOT NULL,
    Role            VARCHAR(50)   NOT NULL,
    ManagerID       INT           NULL
);

CREATE TABLE dbo.stg_ServiceType (
    ServiceID                INT           NOT NULL,
    ServiceName              VARCHAR(100)  NOT NULL,
    Category                 VARCHAR(50)   NOT NULL,
    StandardDurationMinutes  INT           NOT NULL,
    TemperatureSetting       INT           NOT NULL
);

CREATE TABLE dbo.stg_LaundryOrder (
    OrderNumber       VARCHAR(30)   NOT NULL,
    FK_Customer       INT           NOT NULL,
    FK_Employee       INT           NOT NULL,
    IntakeTimestamp   DATETIME2(0)  NOT NULL,
    PromisedDelivery  DATETIME2(0)  NOT NULL,
    ActualCompletion  DATETIME2(0)  NOT NULL,
    OverallStatus     VARCHAR(30)   NOT NULL,
    PaymentMethod     VARCHAR(30)   NOT NULL
);

CREATE TABLE dbo.stg_OrderLine (
    FK_OrderNumber        VARCHAR(30)    NOT NULL,
    FK_ServiceID          INT            NOT NULL,
    MachineID             VARCHAR(20)    NOT NULL,
    WeightProcessedKg     DECIMAL(10, 2) NOT NULL,
    CycleDurationMinutes  INT            NOT NULL,
    RewashWeightKg        DECIMAL(10, 2) NOT NULL,
    InspectionStatus      VARCHAR(30)    NOT NULL
);

CREATE TABLE dbo.stg_MaintenanceLog (
    LogID              INT            NOT NULL,
    MachineID          VARCHAR(20)    NOT NULL,
    DowntimeTimestamp  DATETIME2(0)   NOT NULL,
    LostHours          DECIMAL(5, 2)  NOT NULL,
    FailureReason      VARCHAR(100)   NOT NULL
);
GO