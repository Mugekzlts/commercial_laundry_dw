import os
import sys

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.append(os.path.join(BASE_DIR, "orchestration", "utils"))

from db_utils import get_connection


def run_verification():
    conn = get_connection(database="LaundryDW")
    cursor = conn.cursor()

    print("=== LEVEL 2: INDEXES & CONSTRAINTS VERIFICATION ===")
    cursor.execute("""
        SELECT OBJECT_NAME(object_id) AS TableName, name AS IndexName, type_desc, is_disabled
        FROM sys.indexes
        WHERE OBJECT_NAME(object_id) IN (
            'Fact_Washing_Operations', 'FLAT_TABLE',
            'Dim_Client', 'Dim_Employee', 'Dim_Service', 'Dim_Machine', 'Dim_Date', 'Dim_Time'
        )
        AND name IS NOT NULL
        ORDER BY TableName, IndexName;
    """)
    for row in cursor.fetchall():
        print(f"  {row.TableName:<26} | {row.IndexName:<32} | {row.type_desc:<24} | disabled={row.is_disabled}")

    cursor.execute("""
        SELECT OBJECT_NAME(parent_object_id) AS TableName, name AS ConstraintName, is_disabled, is_not_trusted
        FROM sys.foreign_keys
        ORDER BY TableName, ConstraintName;
    """)
    print("\n=== LEVEL 2 & 4: FOREIGN KEYS TRUST VERIFICATION ===")
    for row in cursor.fetchall():
        print(f"  {row.TableName:<26} | {row.ConstraintName:<28} | disabled={row.is_disabled} | untrusted={row.is_not_trusted}")

    print("\n=== LEVEL 4: TEMPORARY TABLES CLEANUP CHECK ===")
    cursor.execute("""
        SELECT COUNT(*) FROM sys.tables
        WHERE name LIKE 'stg_%' OR name = 'etl_Control';
    """)
    temp_cnt = cursor.fetchone()[0]
    print(f"  Remaining temporary tables in LaundryDW: {temp_cnt} (Expected: 0)")

    print("\n=== LEVEL 5 & 6: ROW COUNTS & SCD TYPE 2 VERIFICATION ===")
    for tbl in ["Dim_Date", "Dim_Time", "Dim_Client", "Dim_Employee", "Dim_Service", "Dim_Machine", "Fact_Washing_Operations", "FLAT_TABLE"]:
        cursor.execute(f"SELECT COUNT(*) FROM dbo.{tbl};")
        print(f"  {tbl:<26}: {cursor.fetchone()[0]:,} rows")

    cursor.execute("""
        SELECT c.Client_SK, c.Name, c.SLA_Hours, c.ValidFrom, c.ValidTo, c.IsCurrent,
               COUNT(f.OrderLine_DD_PK) AS BatchCount, ISNULL(SUM(f.WeightProcessedKg), 0) AS TotalKg
        FROM dbo.Dim_Client c
        LEFT JOIN dbo.Fact_Washing_Operations f ON c.Client_SK = f.Client_SK
        WHERE c.CustomerID = 1
        GROUP BY c.Client_SK, c.Name, c.SLA_Hours, c.ValidFrom, c.ValidTo, c.IsCurrent
        ORDER BY c.Client_SK;
    """)
    print("\n=== SCD TYPE 2 SPLIT (Hilton Gdansk) ===")
    for row in cursor.fetchall():
        print(f"  SK={row.Client_SK} | SLA={row.SLA_Hours}h | {row.ValidFrom}..{row.ValidTo} | IsCurrent={row.IsCurrent} | Lines={row.BatchCount:,} | Kg={row.TotalKg:,.2f}")

    cursor.close()
    conn.close()


if __name__ == "__main__":
    run_verification()