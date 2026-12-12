USE LaundryDW;
GO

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