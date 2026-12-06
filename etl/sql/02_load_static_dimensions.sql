USE LaundryDW;
GO

-- 1. Load new records into Dim_Service (SCD Type 1 / Insert-Only)
DECLARE @MaxServiceSK INT = ISNULL((SELECT MAX(Service_SK) FROM dbo.Dim_Service), 0);

INSERT INTO dbo.Dim_Service (
    Service_SK, ServiceID, ServiceCategory, ServiceName,
    StandardDurationMinutes, DurationCategory,
    TemperatureSetting, TemperatureCategory
)
SELECT
    @MaxServiceSK + ROW_NUMBER() OVER (ORDER BY s.ServiceID) AS Service_SK,
    s.ServiceID,
    s.Category AS ServiceCategory,
    s.ServiceName,
    s.StandardDurationMinutes,
    CASE
        WHEN s.StandardDurationMinutes <= 60  THEN 'Quick Wash (0-60m)'
        WHEN s.StandardDurationMinutes <= 120 THEN 'Standard Wash (61-120m)'
        WHEN s.StandardDurationMinutes <= 240 THEN 'Deep Wash (121-240m)'
        ELSE 'Extended (>240m)'
    END AS DurationCategory,
    s.TemperatureSetting,
    CASE
        WHEN s.TemperatureSetting < 30  THEN 'Cold (<30C)'
        WHEN s.TemperatureSetting <= 50 THEN 'Warm (30-50C)'
        WHEN s.TemperatureSetting <= 70 THEN 'Hot (51-70C)'
        ELSE 'Thermal Disinfection (>71C)'
    END AS TemperatureCategory
FROM dbo.stg_ServiceType s
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Dim_Service d WHERE d.ServiceID = s.ServiceID
);
GO

-- 2. Load distinct MachineIDs from both SQL Order Lines and Excel Maintenance Logs
DECLARE @MaxMachineSK INT = ISNULL((SELECT MAX(Machine_SK) FROM dbo.Dim_Machine), 0);

WITH AllMachines AS (
    SELECT DISTINCT MachineID FROM dbo.stg_OrderLine
    UNION
    SELECT DISTINCT MachineID FROM dbo.stg_MaintenanceLog
)
INSERT INTO dbo.Dim_Machine (Machine_SK, MachineID)
SELECT
    @MaxMachineSK + ROW_NUMBER() OVER (ORDER BY m.MachineID) AS Machine_SK,
    m.MachineID
FROM AllMachines m
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Dim_Machine d WHERE d.MachineID = m.MachineID
);
GO