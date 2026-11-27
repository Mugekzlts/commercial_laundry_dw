USE LaundryDW;
GO

CREATE OR ALTER VIEW dbo.FlatTable
AS
WITH EmpHierarchy AS (
    -- Anchor member: top-level manager (Manager_SK IS NULL)
    SELECT
        e.Employee_SK,
        e.EmployeeID,
        CAST(e.FirstName + ' ' + e.LastName AS VARCHAR(120)) AS EmployeeFullName,
        e.Role,
        e.Manager_SK,
        0 AS HierarchyLevel,
        CAST(e.FirstName + ' ' + e.LastName AS VARCHAR(120)) AS PlantDirector,
        CAST(NULL AS VARCHAR(120)) AS ShiftSupervisor,
        CAST(NULL AS VARCHAR(120)) AS ManagerFullName,
        CAST(e.FirstName + ' ' + e.LastName AS VARCHAR(500)) AS HierarchyPath
    FROM dbo.Dim_Employee e
    WHERE e.Manager_SK IS NULL

    UNION ALL

    -- Recursive member: traverse subordinates down the management chain
    SELECT
        e.Employee_SK,
        e.EmployeeID,
        CAST(e.FirstName + ' ' + e.LastName AS VARCHAR(120)) AS EmployeeFullName,
        e.Role,
        e.Manager_SK,
        h.HierarchyLevel + 1 AS HierarchyLevel,
        h.PlantDirector,
        CASE
            WHEN h.HierarchyLevel + 1 = 1 THEN CAST(e.FirstName + ' ' + e.LastName AS VARCHAR(120))
            ELSE h.ShiftSupervisor
        END AS ShiftSupervisor,
        h.EmployeeFullName AS ManagerFullName,
        CAST(h.HierarchyPath + ' > ' + e.FirstName + ' ' + e.LastName AS VARCHAR(500)) AS HierarchyPath
    FROM dbo.Dim_Employee e
    INNER JOIN EmpHierarchy h ON e.Manager_SK = h.Employee_SK
)
SELECT
    -- Fact Keys & Derived Order Identifier
    f.OrderLine_DD_PK,
    LEFT(f.OrderLine_DD_PK, CHARINDEX('_', f.OrderLine_DD_PK) - 1) AS OrderNumber,

    -- Base Measures
    f.WeightProcessedKg,
    f.CycleDurationMinutes,
    f.RewashWeightKg,
    f.TurnaroundDelayMinutes,
    f.AssociatedLostHours,

    -- Derived Business Attributes
    CASE WHEN f.TurnaroundDelayMinutes <= 0 THEN 'On-Time' ELSE 'Delayed' END AS SLA_Compliance_Status,
    CASE WHEN c.SLA_Hours <= 4 THEN 'Strict SLA (VIP)' ELSE 'Standard SLA' END AS Client_Segment,

    -- Client Attributes
    c.Client_SK,
    c.CustomerID,
    c.Name AS ClientName,
    c.IndustrySector,
    c.BillingType,
    c.SLA_Hours,

    -- Employee & Flattened Recursive Hierarchy Attributes
    eh.Employee_SK,
    eh.EmployeeID,
    eh.EmployeeFullName,
    eh.Role AS EmployeeRole,
    eh.PlantDirector,
    eh.ShiftSupervisor,
    eh.ManagerFullName,
    eh.HierarchyLevel,
    eh.HierarchyPath,

    -- Service Attributes
    s.Service_SK,
    s.ServiceID,
    s.ServiceCategory,
    s.ServiceName,
    s.StandardDurationMinutes,
    s.DurationCategory,
    s.TemperatureSetting,
    s.TemperatureCategory,

    -- Machine Attributes
    m.Machine_SK,
    m.MachineID,

    -- Date Attributes
    d.Date_SK,
    d.FullDate,
    d.[Day],
    d.DayName,
    d.[Month],
    d.MonthName,
    d.[Quarter],
    d.[Year],
    d.DayCategory,

    -- Time Attributes
    t.Time_SK,
    t.FullTime,
    t.[Hour],
    t.[Minute],
    t.TimeCategory
FROM dbo.Fact_Washing_Operations f
INNER JOIN dbo.Dim_Client   c  ON f.Client_SK     = c.Client_SK
INNER JOIN EmpHierarchy     eh ON f.Employee_SK   = eh.Employee_SK
INNER JOIN dbo.Dim_Service  s  ON f.Service_SK    = s.Service_SK
INNER JOIN dbo.Dim_Machine  m  ON f.Machine_SK    = m.Machine_SK
INNER JOIN dbo.Dim_Date     d  ON f.IntakeDate_SK = d.Date_SK
INNER JOIN dbo.Dim_Time     t  ON f.IntakeTime_SK = t.Time_SK;
GO

-- Quick verification
SELECT OrderLine_DD_PK, ClientName, EmployeeFullName, ManagerFullName, PlantDirector, HierarchyPath, SLA_Compliance_Status
FROM dbo.FlatTable;
GO