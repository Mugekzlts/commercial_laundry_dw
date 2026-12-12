USE LaundryDW;
GO

DECLARE @EffectiveDate DATE = (
    SELECT CAST(ParamValue AS DATE)
    FROM dbo.etl_Control
    WHERE ParamName = 'EffectiveDate'
);

-- Expire current records where tracked attributes changed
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

-- Insert new clients and new active versions of modified clients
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