USE LaundryDW;
GO

;WITH DailyDowntime AS (
    -- Pre-aggregate breakdown hours per machine and calendar day to prevent fan-out
    SELECT
        MachineID,
        CAST(DowntimeTimestamp AS DATE) AS DowntimeDate,
        SUM(LostHours) AS TotalLostHours
    FROM dbo.stg_MaintenanceLog
    GROUP BY MachineID, CAST(DowntimeTimestamp AS DATE)
)
INSERT INTO dbo.Fact_Washing_Operations (
    OrderLine_DD_PK,
    IntakeDate_SK,
    IntakeTime_SK,
    Client_SK,
    Employee_SK,
    Service_SK,
    Machine_SK,
    WeightProcessedKg,
    CycleDurationMinutes,
    RewashWeightKg,
    TurnaroundDelayMinutes,
    AssociatedLostHours
)
SELECT
    ol.FK_OrderNumber + '_' + CAST(ol.FK_ServiceID AS VARCHAR(20)) AS OrderLine_DD_PK,
    CAST(CONVERT(VARCHAR(8), o.IntakeTimestamp, 112) AS INT) AS IntakeDate_SK,
    (DATEPART(HOUR, o.IntakeTimestamp) * 100) + DATEPART(MINUTE, o.IntakeTimestamp) AS IntakeTime_SK,
    c.Client_SK,
    e.Employee_SK,
    s.Service_SK,
    m.Machine_SK,
    ol.WeightProcessedKg,
    ol.CycleDurationMinutes,
    ol.RewashWeightKg,
    CASE
        WHEN DATEDIFF(MINUTE, o.PromisedDelivery, o.ActualCompletion) > 0
            THEN DATEDIFF(MINUTE, o.PromisedDelivery, o.ActualCompletion)
        ELSE 0
    END AS TurnaroundDelayMinutes,
    ISNULL(dd.TotalLostHours, 0.00) AS AssociatedLostHours
FROM dbo.stg_OrderLine ol
INNER JOIN dbo.stg_LaundryOrder o
    ON ol.FK_OrderNumber = o.OrderNumber
INNER JOIN dbo.Dim_Client c
    ON o.FK_Customer = c.CustomerID
   AND CAST(o.IntakeTimestamp AS DATE) BETWEEN c.ValidFrom AND c.ValidTo
INNER JOIN dbo.Dim_Employee e
    ON o.FK_Employee = e.EmployeeID
   AND CAST(o.IntakeTimestamp AS DATE) BETWEEN e.ValidFrom AND e.ValidTo
INNER JOIN dbo.Dim_Service s
    ON ol.FK_ServiceID = s.ServiceID
INNER JOIN dbo.Dim_Machine m
    ON ol.MachineID = m.MachineID
LEFT JOIN DailyDowntime dd
    ON ol.MachineID = dd.MachineID
   AND CAST(o.IntakeTimestamp AS DATE) = dd.DowntimeDate
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Fact_Washing_Operations f
    WHERE f.OrderLine_DD_PK = ol.FK_OrderNumber + '_' + CAST(ol.FK_ServiceID AS VARCHAR(20))
);
GO

-- Compress newly inserted delta rowgroups in Clustered Columnstore Index
ALTER INDEX CCI_Fact_Washing_Operations
    ON dbo.Fact_Washing_Operations
    REORGANIZE WITH (COMPRESS_ALL_ROW_GROUPS = ON);
GO