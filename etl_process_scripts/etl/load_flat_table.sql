USE LaundryDW;
GO

IF OBJECT_ID(N'dbo.FLAT_TABLE', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.FLAT_TABLE (
        OrderLine_DD_PK          VARCHAR(50)    NOT NULL,
        OrderNumber              VARCHAR(50)    NULL,
        WeightProcessedKg        DECIMAL(10, 2) NOT NULL,
        CycleDurationMinutes     INT            NOT NULL,
        RewashWeightKg           DECIMAL(10, 2) NOT NULL,
        TurnaroundDelayMinutes   INT            NOT NULL,
        AssociatedLostHours      DECIMAL(5, 2)  NOT NULL,
        SLA_Compliance_Status    VARCHAR(10)    NOT NULL,
        Client_Segment           VARCHAR(20)    NOT NULL,
        Client_SK                INT            NOT NULL,
        CustomerID               INT            NOT NULL,
        ClientName               VARCHAR(100)   NOT NULL,
        IndustrySector           VARCHAR(50)    NOT NULL,
        BillingType              VARCHAR(30)    NOT NULL,
        SLA_Hours                INT            NOT NULL,
        Employee_SK              INT            NOT NULL,
        EmployeeID               INT            NOT NULL,
        EmployeeFullName         VARCHAR(120)   NULL,
        EmployeeRole             VARCHAR(50)    NOT NULL,
        PlantDirector            VARCHAR(120)   NULL,
        ShiftSupervisor          VARCHAR(120)   NULL,
        ManagerFullName          VARCHAR(120)   NULL,
        HierarchyLevel           INT            NULL,
        HierarchyPath            VARCHAR(500)   NULL,
        Service_SK               INT            NOT NULL,
        ServiceID                INT            NOT NULL,
        ServiceCategory          VARCHAR(50)    NOT NULL,
        ServiceName              VARCHAR(100)   NOT NULL,
        StandardDurationMinutes  INT            NOT NULL,
        DurationCategory         VARCHAR(30)    NOT NULL,
        TemperatureSetting       INT            NOT NULL,
        TemperatureCategory      VARCHAR(35)    NOT NULL,
        Machine_SK               INT            NOT NULL,
        MachineID                VARCHAR(20)    NOT NULL,
        Date_SK                  INT            NOT NULL,
        FullDate                 DATE           NOT NULL,
        [Day]                    INT            NOT NULL,
        DayName                  VARCHAR(15)    NOT NULL,
        [Month]                  INT            NOT NULL,
        MonthName                VARCHAR(15)    NOT NULL,
        [Quarter]                INT            NOT NULL,
        [Year]                   INT            NOT NULL,
        DayCategory              VARCHAR(15)    NOT NULL,
        Time_SK                  INT            NOT NULL,
        FullTime                 TIME(0)        NOT NULL,
        [Hour]                   INT            NOT NULL,
        [Minute]                 INT            NOT NULL,
        TimeCategory             VARCHAR(30)    NOT NULL
    );
END
GO

TRUNCATE TABLE dbo.FLAT_TABLE;

INSERT INTO dbo.FLAT_TABLE (
    OrderLine_DD_PK,
    OrderNumber,
    WeightProcessedKg,
    CycleDurationMinutes,
    RewashWeightKg,
    TurnaroundDelayMinutes,
    AssociatedLostHours,
    SLA_Compliance_Status,
    Client_Segment,
    Client_SK,
    CustomerID,
    ClientName,
    IndustrySector,
    BillingType,
    SLA_Hours,
    Employee_SK,
    EmployeeID,
    EmployeeFullName,
    EmployeeRole,
    PlantDirector,
    ShiftSupervisor,
    ManagerFullName,
    HierarchyLevel,
    HierarchyPath,
    Service_SK,
    ServiceID,
    ServiceCategory,
    ServiceName,
    StandardDurationMinutes,
    DurationCategory,
    TemperatureSetting,
    TemperatureCategory,
    Machine_SK,
    MachineID,
    Date_SK,
    FullDate,
    [Day],
    DayName,
    [Month],
    MonthName,
    [Quarter],
    [Year],
    DayCategory,
    Time_SK,
    FullTime,
    [Hour],
    [Minute],
    TimeCategory
)
SELECT
    OrderLine_DD_PK,
    OrderNumber,
    WeightProcessedKg,
    CycleDurationMinutes,
    RewashWeightKg,
    TurnaroundDelayMinutes,
    AssociatedLostHours,
    SLA_Compliance_Status,
    Client_Segment,
    Client_SK,
    CustomerID,
    ClientName,
    IndustrySector,
    BillingType,
    SLA_Hours,
    Employee_SK,
    EmployeeID,
    EmployeeFullName,
    EmployeeRole,
    PlantDirector,
    ShiftSupervisor,
    ManagerFullName,
    HierarchyLevel,
    HierarchyPath,
    Service_SK,
    ServiceID,
    ServiceCategory,
    ServiceName,
    StandardDurationMinutes,
    DurationCategory,
    TemperatureSetting,
    TemperatureCategory,
    Machine_SK,
    MachineID,
    Date_SK,
    FullDate,
    [Day],
    DayName,
    [Month],
    MonthName,
    [Quarter],
    [Year],
    DayCategory,
    Time_SK,
    FullTime,
    [Hour],
    [Minute],
    TimeCategory
FROM dbo.FlatTable;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'CCI_FLAT_TABLE'
      AND object_id = OBJECT_ID(N'dbo.FLAT_TABLE')
)
BEGIN
    CREATE CLUSTERED COLUMNSTORE INDEX CCI_FLAT_TABLE
        ON dbo.FLAT_TABLE;
END
ELSE
BEGIN
    ALTER INDEX CCI_FLAT_TABLE
        ON dbo.FLAT_TABLE
        REORGANIZE WITH (COMPRESS_ALL_ROW_GROUPS = ON);
END
GO