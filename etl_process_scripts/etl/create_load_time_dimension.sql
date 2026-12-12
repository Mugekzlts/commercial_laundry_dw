USE LaundryDW;
GO

WITH Numbers AS (
    SELECT 0 AS n
    UNION ALL
    SELECT n + 1 FROM Numbers WHERE n < 1439
),
MinutesCalc AS (
    SELECT n / 60 AS Hr, n % 60 AS Mn
    FROM Numbers
)
INSERT INTO dbo.Dim_Time (
    Time_SK, FullTime, [Hour], [Minute], TimeCategory
)
SELECT
    (Hr * 100) + Mn AS Time_SK,
    TIMEFROMPARTS(Hr, Mn, 0, 0, 0) AS FullTime,
    Hr AS [Hour],
    Mn AS [Minute],
    CASE
        WHEN Hr BETWEEN 6  AND 11 THEN 'Morning (06:00-11:59)'
        WHEN Hr BETWEEN 12 AND 17 THEN 'Afternoon (12:00-17:59)'
        WHEN Hr BETWEEN 18 AND 23 THEN 'Evening (18:00-23:59)'
        ELSE 'Night (00:00-05:59)'
    END AS TimeCategory
FROM MinutesCalc mc
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Dim_Time t WHERE t.Time_SK = (mc.Hr * 100) + mc.Mn
)
OPTION (MAXRECURSION 1440);
GO