import pyodbc
from config import get_connection_string


def run_verification():
    conn = pyodbc.connect(get_connection_string())
    cursor = conn.cursor()

    print("=== 1. DATA WAREHOUSE TABLE ROW COUNTS ===")
    tables = [
        "Dim_Date", "Dim_Time", "Dim_Client", "Dim_Employee",
        "Dim_Service", "Dim_Machine", "Fact_Washing_Operations", "FLAT_TABLE"
    ]
    for tbl in tables:
        cursor.execute(f"SELECT COUNT(*) FROM dbo.{tbl};")
        cnt = cursor.fetchone()[0]
        print(f"  {tbl:<26}: {cnt:,} rows")

    print("\n=== 2. SCD TYPE 2 HISTORY CHECK (Dim_Client) ===")
    cursor.execute("""
        SELECT Client_SK, CustomerID, Name, SLA_Hours, ValidFrom, ValidTo, IsCurrent
        FROM dbo.Dim_Client
        WHERE CustomerID = 1
        ORDER BY Client_SK;
    """)
    for row in cursor.fetchall():
        print(f"  {row}")

    print("\n=== 3. SCD TYPE 2 HISTORY CHECK (Dim_Employee) ===")
    cursor.execute("""
        SELECT Employee_SK, EmployeeID, FirstName, LastName, Role, Manager_SK, ValidFrom, ValidTo, IsCurrent
        FROM dbo.Dim_Employee
        WHERE EmployeeID = 2
        ORDER BY Employee_SK;
    """)
    for row in cursor.fetchall():
        print(f"  {row}")

    print("\n=== 4. FACT VOLUME BY CLIENT SLA VERSION (SCD2 JOIN VERIFICATION) ===")
    cursor.execute("""
        SELECT c.Name, c.SLA_Hours, c.IsCurrent, COUNT(*) AS BatchCount, SUM(f.WeightProcessedKg) AS TotalKg
        FROM dbo.Fact_Washing_Operations f
        INNER JOIN dbo.Dim_Client c ON f.Client_SK = c.Client_SK
        WHERE c.CustomerID = 1
        GROUP BY c.Name, c.SLA_Hours, c.IsCurrent
        ORDER BY c.SLA_Hours DESC;
    """)
    for row in cursor.fetchall():
        print(f"  {row}")

    cursor.close()
    conn.close()


if __name__ == "__main__":
    run_verification()