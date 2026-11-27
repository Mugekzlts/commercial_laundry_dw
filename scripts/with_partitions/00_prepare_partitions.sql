USE master;
GO

IF DB_ID(N'LaundryDW') IS NULL
BEGIN
    CREATE DATABASE LaundryDW;
END
GO

USE LaundryDW;
GO

-- Monthly range partition function based on IntakeDate_SK (YYYYMMDD)
CREATE PARTITION FUNCTION PF_IntakeDate_Monthly (INT)
AS RANGE RIGHT FOR VALUES (
    20260101, 20260201, 20260301, 20260401,
    20260501, 20260601, 20260701, 20260801,
    20260901, 20261001, 20261101, 20261201,
    20270101
);
GO

-- Partition scheme mapping all monthly partitions to the PRIMARY filegroup
CREATE PARTITION SCHEME PS_IntakeDate_Monthly
AS PARTITION PF_IntakeDate_Monthly
ALL TO ([PRIMARY]);
GO