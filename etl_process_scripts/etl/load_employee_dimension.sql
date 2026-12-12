USE LaundryDW;
GO

DECLARE @EffectiveDate DATE = (
    SELECT CAST(ParamValue AS DATE)
    FROM dbo.etl_Control
    WHERE ParamName = 'EffectiveDate'
);

-- Expire active employee versions where Role or Name changed
UPDATE d
SET
    d.ValidTo   = DATEADD(DAY, -1, @EffectiveDate),
    d.IsCurrent = '0'
FROM dbo.Dim_Employee d
INNER JOIN dbo.stg_Employee s ON d.EmployeeID = s.EmployeeID
WHERE d.IsCurrent = '1'
  AND (
      d.Role      <> s.Role OR
      d.FirstName <> s.FirstName OR
      d.LastName  <> s.LastName
  );

-- Insert new employees and new active versions
DECLARE @MaxEmpSK INT = ISNULL((SELECT MAX(Employee_SK) FROM dbo.Dim_Employee), 0);

INSERT INTO dbo.Dim_Employee (
    Employee_SK, EmployeeID, FirstName, LastName, Role,
    Manager_SK, ValidFrom, ValidTo, IsCurrent
)
SELECT
    @MaxEmpSK + ROW_NUMBER() OVER (ORDER BY s.EmployeeID) AS Employee_SK,
    s.EmployeeID,
    s.FirstName,
    s.LastName,
    s.Role,
    NULL AS Manager_SK,
    @EffectiveDate AS ValidFrom,
    CAST('9999-12-31' AS DATE) AS ValidTo,
    '1' AS IsCurrent
FROM dbo.stg_Employee s
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Dim_Employee d
    WHERE d.EmployeeID = s.EmployeeID AND d.IsCurrent = '1'
);

-- Resolve recursive Manager_SK to active supervisor's Employee_SK
UPDATE e
SET e.Manager_SK = mgr.Employee_SK
FROM dbo.Dim_Employee e
INNER JOIN dbo.stg_Employee s
    ON e.EmployeeID = s.EmployeeID
INNER JOIN dbo.Dim_Employee mgr
    ON s.ManagerID = mgr.EmployeeID AND mgr.IsCurrent = '1'
WHERE e.IsCurrent = '1'
  AND s.ManagerID IS NOT NULL;
GO