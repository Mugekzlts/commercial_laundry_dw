USE LaundryDW;
GO

-- 1. Populate Dim_Date (Full calendar for 2026, idempotent)
SET DATEFIRST 1; -- Monday = 1

WITH DateSeries AS (
    SELECT CAST('2026-01-01' AS DATE) AS CalDate
    UNION ALL
    SELECT DATEADD(DAY, 1, CalDate)
    FROM DateSeries
    WHERE CalDate < '2026-12-31'
)
INSERT INTO dbo.Dim_Date (
    Date_SK, FullDate, [Day], DayName, [Month], MonthName, [Quarter], [Year], DayCategory
)
SELECT
    CAST(CONVERT(VARCHAR(8), CalDate, 112) AS INT) AS Date_SK,
    CalDate AS FullDate,
    DAY(CalDate) AS [Day],
    DATENAME(WEEKDAY, CalDate) AS DayName,
    MONTH(CalDate) AS [Month],
    DATENAME(MONTH, CalDate) AS MonthName,
    DATEPART(QUARTER, CalDate) AS [Quarter],
    YEAR(CalDate) AS [Year],
    CASE
        WHEN FORMAT(CalDate, 'MM-dd') IN (
            '01-01', '01-06', '04-05', '04-06', '05-01', '05-03',
            '05-24', '06-04', '08-15', '11-01', '11-11', '12-25', '12-26'
        ) THEN 'Holiday'
        WHEN DATEPART(WEEKDAY, CalDate) IN (6, 7) THEN 'Weekend'
        ELSE 'Weekday'
    END AS DayCategory
FROM DateSeries ds
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Dim_Date d
    WHERE d.Date_SK = CAST(CONVERT(VARCHAR(8), ds.CalDate, 112) AS INT)
)
OPTION (MAXRECURSION 366);
GO

-- 2. Populate Dim_Time (All 1,440 minutes of a 24-hour day, idempotent)
WITH Numbers AS (
    SELECT 0 AS n
    UNION ALL
    SELECT n + 1 FROM Numbers WHERE n < 1439
),
MinutesCalc AS (
    SELECT
        n / 60 AS Hr,
        n % 60 AS Mn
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