USE LaundryDW;
GO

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