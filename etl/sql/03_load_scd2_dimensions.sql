USE LaundryDW;
GO

DECLARE @EffectiveDate DATE = (
    SELECT CAST(ParamValue AS DATE)
    FROM dbo.etl_Control
    WHERE ParamName = 'EffectiveDate'
);

-- ============================================================================
-- 1. Dim_Client (SCD Type 2: Track SLA_Hours, Name, IndustrySector, BillingType)
-- ============================================================================

-- Step 1a: Expire active records whose tracked attributes changed
UPDATE d
SET
    d.ValidTo   = DATEADD(DAY, -1, @EffectiveDate),
    d.IsCurrent = '0'
FROM dbo.Dim_Client d
INNER JOIN dbo.stg_Client s ON d.CustomerID = s.CustomerID
WHERE d.IsCurrent = '1'
  AND (
      d.SLA_Hours      <> s.SLA_Hours OR
      d.Name           <> s.Name OR
      d.IndustrySector <> s.IndustrySector OR
      d.BillingType    <> s.BillingType
  );

-- Step 1b: Insert new clients and new active versions of changed clients
DECLARE @MaxClientSK INT = ISNULL((SELECT MAX(Client_SK) FROM dbo.Dim_Client), 0);

INSERT INTO dbo.Dim_Client (
    Client_SK, CustomerID, Name, IndustrySector, BillingType,
    SLA_Hours, ValidFrom, ValidTo, IsCurrent
)
SELECT
    @MaxClientSK + ROW_NUMBER() OVER (ORDER BY s.CustomerID) AS Client_SK,
    s.CustomerID,
    s.Name,
    s.IndustrySector,
    s.BillingType,
    s.SLA_Hours,
    @EffectiveDate AS ValidFrom,
    CAST('9999-12-31' AS DATE) AS ValidTo,
    '1' AS IsCurrent
FROM dbo.stg_Client s
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Dim_Client d
    WHERE d.CustomerID = s.CustomerID AND d.IsCurrent = '1'
);
GO

-- ============================================================================
-- 2. Dim_Employee (SCD Type 2: Track Role promotions & Recursive Manager_SK)
-- ============================================================================

DECLARE @EffectiveDateEmp DATE = (
    SELECT CAST(ParamValue AS DATE)
    FROM dbo.etl_Control
    WHERE ParamName = 'EffectiveDate'
);

-- Step 2a: Expire active employee records whose Role or Name changed
UPDATE d
SET
    d.ValidTo   = DATEADD(DAY, -1, @EffectiveDateEmp),
    d.IsCurrent = '0'
FROM dbo.Dim_Employee d
INNER JOIN dbo.stg_Employee s ON d.EmployeeID = s.EmployeeID
WHERE d.IsCurrent = '1'
  AND (
      d.Role      <> s.Role OR
      d.FirstName <> s.FirstName OR
      d.LastName  <> s.LastName
  );

-- Step 2b: Insert new employees and new active versions (Manager_SK resolved next)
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
    @EffectiveDateEmp AS ValidFrom,
    CAST('9999-12-31' AS DATE) AS ValidTo,
    '1' AS IsCurrent
FROM dbo.stg_Employee s
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Dim_Employee d
    WHERE d.EmployeeID = s.EmployeeID AND d.IsCurrent = '1'
);

-- Step 2c: Resolve recursive Manager_SK to active supervisor's Employee_SK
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