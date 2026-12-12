USE master;
GO

IF DB_ID(N'LaundryMaster') IS NULL
BEGIN
    CREATE DATABASE LaundryMaster;
END
GO

USE LaundryMaster;
GO

DROP TABLE IF EXISTS dbo.ORDER_LINE;
DROP TABLE IF EXISTS dbo.LAUNDRY_ORDER;
DROP TABLE IF EXISTS dbo.SERVICE_TYPE;
DROP TABLE IF EXISTS dbo.EMPLOYEE;
DROP TABLE IF EXISTS dbo.CLIENT;
GO

CREATE TABLE dbo.CLIENT (
    CustomerID      INT           NOT NULL PRIMARY KEY,
    Name            VARCHAR(100)  NOT NULL,
    IndustrySector  VARCHAR(50)   NOT NULL,
    BillingType     VARCHAR(30)   NOT NULL,
    SLA_Hours       INT           NOT NULL
);

CREATE TABLE dbo.EMPLOYEE (
    EmployeeID      INT           NOT NULL PRIMARY KEY,
    FirstName       VARCHAR(50)   NOT NULL,
    LastName        VARCHAR(50)   NOT NULL,
    Role            VARCHAR(50)   NOT NULL,
    ManagerID       INT           NULL REFERENCES dbo.EMPLOYEE(EmployeeID)
);

CREATE TABLE dbo.SERVICE_TYPE (
    ServiceID                INT           NOT NULL PRIMARY KEY,
    ServiceName              VARCHAR(100)  NOT NULL,
    Category                 VARCHAR(50)   NOT NULL,
    StandardDurationMinutes  INT           NOT NULL,
    TemperatureSetting       INT           NOT NULL
);

CREATE TABLE dbo.LAUNDRY_ORDER (
    OrderNumber       VARCHAR(30)   NOT NULL PRIMARY KEY,
    FK_Customer       INT           NOT NULL REFERENCES dbo.CLIENT(CustomerID),
    FK_Employee       INT           NOT NULL REFERENCES dbo.EMPLOYEE(EmployeeID),
    IntakeTimestamp   DATETIME2(0)  NOT NULL,
    PromisedDelivery  DATETIME2(0)  NOT NULL,
    ActualCompletion  DATETIME2(0)  NOT NULL,
    OverallStatus     VARCHAR(30)   NOT NULL,
    PaymentMethod     VARCHAR(30)   NOT NULL
);

CREATE TABLE dbo.ORDER_LINE (
    FK_OrderNumber        VARCHAR(30)    NOT NULL REFERENCES dbo.LAUNDRY_ORDER(OrderNumber),
    FK_ServiceID          INT            NOT NULL REFERENCES dbo.SERVICE_TYPE(ServiceID),
    MachineID             VARCHAR(20)    NOT NULL,
    WeightProcessedKg     DECIMAL(10, 2) NOT NULL,
    CycleDurationMinutes  INT            NOT NULL,
    RewashWeightKg        DECIMAL(10, 2) NOT NULL,
    InspectionStatus      VARCHAR(30)    NOT NULL,
    CONSTRAINT PK_ORDER_LINE PRIMARY KEY (FK_OrderNumber, FK_ServiceID)
);
GO