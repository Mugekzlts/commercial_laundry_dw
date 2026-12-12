USE LaundryDW;
GO

-- 1. Aylýk Bölümleme (Partition) Daðýlýmý Kanýtý (Ocak: 5 satýr, Þubat: 5 satýr)
SELECT
    $PARTITION.PF_IntakeDate_Monthly(IntakeDate_SK) AS PartitionNumber,
    MIN(IntakeDate_SK) AS MinDateSK,
    MAX(IntakeDate_SK) AS MaxDateSK,
    COUNT(*) AS RowCnt
FROM dbo.Fact_Washing_Operations
GROUP BY $PARTITION.PF_IntakeDate_Monthly(IntakeDate_SK)
ORDER BY PartitionNumber;

-- 2. FlatTable Görünümü & Recursive CTE Yönetici Zinciri (+3 Puan Kanýtý)
SELECT
    OrderLine_DD_PK,
    ClientName,
    Client_Segment,
    EmployeeFullName,
    EmployeeRole,
    HierarchyPath,
    SLA_Compliance_Status
FROM dbo.FlatTable;

-- 3. Cube Sorgu 1 Doðrulamasý: Hizmet Kategorisine Göre Süre, Gecikme ve Rewash Rate (%)
SELECT
    ServiceCategory,
    CAST(AVG(CAST(CycleDurationMinutes AS DECIMAL(10,2))) AS DECIMAL(10,2)) AS AvgCycleMin,
    CAST(AVG(CAST(TurnaroundDelayMinutes AS DECIMAL(10,2))) AS DECIMAL(10,2)) AS AvgDelayMin,
    CAST(SUM(RewashWeightKg) * 100.0 / NULLIF(SUM(WeightProcessedKg), 0) AS DECIMAL(10,2)) AS RewashRatePct
FROM dbo.FlatTable
GROUP BY ServiceCategory;

-- 4. Cube Sorgu 2 Doðrulamasý: SCD Type 2 Geçmiþi & Sektör Bazlý Aðýrlýk
SELECT
    IndustrySector,
    Client_Segment,
    ClientName,
    SUM(WeightProcessedKg) AS TotalWeightKg
FROM dbo.FlatTable
GROUP BY IndustrySector, Client_Segment, ClientName;

-- 5. Cube Sorgu 3 Doðrulamasý: Tekil Sipariþ Bazlý SLA Uyum Oraný (%62.50 = 5/8)
SELECT
    COUNT(DISTINCT OrderNumber) AS DistinctOrders,
    COUNT(DISTINCT CASE WHEN SLA_Compliance_Status = 'On-Time' THEN OrderNumber END) AS OnTimeOrders,
    CAST(COUNT(DISTINCT CASE WHEN SLA_Compliance_Status = 'On-Time' THEN OrderNumber END) * 100.0
         / NULLIF(COUNT(DISTINCT OrderNumber), 0) AS DECIMAL(10,2)) AS SLACompliancePct
FROM dbo.FlatTable;

-- 6. Cube Sorgu 5 Doðrulamasý: Aylýk Hacim Büyüme Hedefi (Ocak 500 kg -> Þubat 560 kg = %12.00)
WITH Monthly AS (
    SELECT [Year], [Month], SUM(WeightProcessedKg) AS TotalWeight
    FROM dbo.FlatTable
    GROUP BY [Year], [Month]
)
SELECT
    [Year],
    [Month],
    TotalWeight,
    LAG(TotalWeight) OVER (ORDER BY [Year], [Month]) AS PrevMonthWeight,
    CAST((TotalWeight - LAG(TotalWeight) OVER (ORDER BY [Year], [Month])) * 100.0
         / NULLIF(LAG(TotalWeight) OVER (ORDER BY [Year], [Month]), 0) AS DECIMAL(10,2)) AS MoMGrowthPct
FROM Monthly;
GO