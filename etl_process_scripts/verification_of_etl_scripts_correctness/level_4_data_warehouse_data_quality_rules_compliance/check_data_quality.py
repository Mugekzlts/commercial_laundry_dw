import os
import re
from utils.db_helper import get_dw_connection
from utils.sql_parser import ROOT_DIR, read_sql_clean, strip_sql_comments


def run() -> bool:
    ok = True
    etl_dir = os.path.join(ROOT_DIR, "etl")

    fact_sql = strip_sql_comments(read_sql_clean(os.path.join(etl_dir, "load_washing_operations_fact.sql")))
    if not re.search(r"WHERE\s+NOT\s+EXISTS\s*\(.*?OrderLine_DD_PK", fact_sql, re.IGNORECASE | re.DOTALL):
        print("  [FAIL] Fact load script lacks WHERE NOT EXISTS duplicate filter on OrderLine_DD_PK.")
        ok = False

    for dim_file in ["load_service_dimension.sql", "load_machine_dimension.sql", "create_load_date_dimension.sql", "create_load_time_dimension.sql"]:
        dsql = strip_sql_comments(read_sql_clean(os.path.join(etl_dir, dim_file)))
        if "NOT EXISTS" not in dsql.upper():
            print(f"  [FAIL] {dim_file}: Missing NOT EXISTS idempotency guard.")
            ok = False

    for scd_file in ["load_client_dimension.sql", "load_employee_dimension.sql"]:
        ssql = strip_sql_comments(read_sql_clean(os.path.join(etl_dir, scd_file)))
        if re.search(r"\bDELETE\s+FROM\b", ssql, re.IGNORECASE):
            print(f"  [FAIL] {scd_file}: DELETE detected on SCD2 dimension (must retain history).")
            ok = False
        if "IsCurrent = '0'" not in ssql or "IsCurrent = '1'" not in ssql:
            print(f"  [FAIL] {scd_file}: Missing SCD2 IsCurrent '0' -> '1' transition.")
            ok = False

    conn = get_dw_connection("LaundryDW")
    cursor = conn.cursor()

    cursor.execute("SELECT name FROM sys.tables WHERE name LIKE 'stg_%' OR name = 'etl_Control';")
    leftover = [r[0] for r in cursor.fetchall()]
    if leftover:
        print(f"  [FAIL] Temporary staging tables not cleaned up: {leftover}")
        ok = False

    cursor.execute("SELECT CustomerID FROM dbo.Dim_Client WHERE IsCurrent = '1' GROUP BY CustomerID HAVING COUNT(*) <> 1;")
    if cursor.fetchall():
        print("  [FAIL] Dim_Client active record uniqueness violated.")
        ok = False

    cursor.execute("SELECT EmployeeID FROM dbo.Dim_Employee WHERE IsCurrent = '1' GROUP BY EmployeeID HAVING COUNT(*) <> 1;")
    if cursor.fetchall():
        print("  [FAIL] Dim_Employee active record uniqueness violated.")
        ok = False

    cursor.close()
    conn.close()

    if ok:
        print("  [PASS] Duplicate anti-joins, SCD2 history preservation, and zero leftover staging tables verified.")
    return ok