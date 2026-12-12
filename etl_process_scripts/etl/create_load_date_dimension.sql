USE LaundryDW;
GO

SET DATEFIRST 1;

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