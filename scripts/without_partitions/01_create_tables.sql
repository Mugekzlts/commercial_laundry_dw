USE master;
GO

IF DB_ID(N'LaundryDW') IS NULL
BEGIN
    CREATE DATABASE LaundryDW;
END
GO

USE LaundryDW;
GO

-- To make it run again, clean up any old tables, if any.
DROP TABLE IF EXISTS dbo.Fact_Washing_Operations;
DROP TABLE IF EXISTS dbo.Dim_Client;
DROP TABLE IF EXISTS dbo.Dim_Employee;
DROP TABLE IF EXISTS dbo.Dim_Service;
DROP TABLE IF EXISTS dbo.Dim_Machine;
DROP TABLE IF EXISTS dbo.Dim_Date;
DROP TABLE IF EXISTS dbo.Dim_Time;
GO

-- 1. Dim_Client (SCD Type 2)
CREATE TABLE dbo.Dim_Client (
    Client_SK       INT           NOT NULL,
    CustomerID      INT           NOT NULL,
    Name            VARCHAR(100)  NOT NULL,
    IndustrySector  VARCHAR(50)   NOT NULL,
    BillingType     VARCHAR(30)   NOT NULL,
    SLA_Hours       INT           NOT NULL,
    ValidFrom       DATE          NOT NULL,
    ValidTo         DATE          NOT NULL,
    IsCurrent       CHAR(1)       NOT NULL
);
GO

-- 2. Dim_Employee (SCD Type 2 & Recursive Hierarchy)
CREATE TABLE dbo.Dim_Employee (
    Employee_SK     INT           NOT NULL,
    EmployeeID      INT           NOT NULL,
    FirstName       VARCHAR(50)   NOT NULL,
    LastName        VARCHAR(50)   NOT NULL,
    Role            VARCHAR(50)   NOT NULL,
    Manager_SK      INT           NULL,
    ValidFrom       DATE          NOT NULL,
    ValidTo         DATE          NOT NULL,
    IsCurrent       CHAR(1)       NOT NULL
);
GO

-- 3. Dim_Service
CREATE TABLE dbo.Dim_Service (
    Service_SK               INT           NOT NULL,
    ServiceID                INT           NOT NULL,
    ServiceCategory          VARCHAR(50)   NOT NULL,
    ServiceName              VARCHAR(100)  NOT NULL,
    StandardDurationMinutes  INT           NOT NULL,
    DurationCategory         VARCHAR(30)   NOT NULL,
    TemperatureSetting       INT           NOT NULL,
    TemperatureCategory      VARCHAR(35)   NOT NULL
);
GO

-- 4. Dim_Machine
CREATE TABLE dbo.Dim_Machine (
    Machine_SK      INT           NOT NULL,
    MachineID       VARCHAR(20)   NOT NULL
);
GO

-- 5. Dim_Date
CREATE TABLE dbo.Dim_Date (
    Date_SK         INT           NOT NULL,
    FullDate        DATE          NOT NULL,
    [Day]           INT           NOT NULL,
    DayName         VARCHAR(15)   NOT NULL,
    [Month]         INT           NOT NULL,
    MonthName       VARCHAR(15)   NOT NULL,
    [Quarter]       INT           NOT NULL,
    [Year]          INT           NOT NULL,
    DayCategory     VARCHAR(15)   NOT NULL
);
GO

-- 6. Dim_Time
CREATE TABLE dbo.Dim_Time (
    Time_SK         INT           NOT NULL,
    FullTime        TIME(0)       NOT NULL,
    [Hour]          INT           NOT NULL,
    [Minute]        INT           NOT NULL,
    TimeCategory    VARCHAR(30)   NOT NULL
);
GO

-- 7. Fact_Washing_Operations
CREATE TABLE dbo.Fact_Washing_Operations (
    OrderLine_DD_PK          VARCHAR(50)    NOT NULL,
    IntakeDate_SK            INT            NOT NULL,
    IntakeTime_SK            INT            NOT NULL,
    Client_SK                INT            NOT NULL,
    Employee_SK              INT            NOT NULL,
    Service_SK               INT            NOT NULL,
    Machine_SK               INT            NOT NULL,
    WeightProcessedKg        DECIMAL(10, 2) NOT NULL,
    CycleDurationMinutes     INT            NOT NULL,
    RewashWeightKg           DECIMAL(10, 2) NOT NULL,
    TurnaroundDelayMinutes   INT            NOT NULL,
    AssociatedLostHours      DECIMAL(5, 2)  NOT NULL
);
GO