import os
import re
from utils.db_helper import get_dw_connection
from utils.sql_parser import REPO_DIR, ROOT_DIR, read_sql_clean, strip_sql_comments


def run() -> bool:
    ok = True
    etl_dir = os.path.join(ROOT_DIR, "etl")

    fact_sql = strip_sql_comments(read_sql_clean(os.path.join(etl_dir, "load_washing_operations_fact.sql")))
    if "BETWEEN c.ValidFrom AND c.ValidTo" not in fact_sql or "BETWEEN e.ValidFrom AND e.ValidTo" not in fact_sql:
        print("  [FAIL] Fact load missing point-in-time SCD2 BETWEEN ValidFrom AND ValidTo joins.")
        ok = False

    if "GROUP BY MachineID, CAST(DowntimeTimestamp AS DATE)" not in fact_sql:
        print("  [FAIL] Fact load missing daily machine downtime pre-aggregation (fan-out risk).")
        ok = False

    svc_sql = strip_sql_comments(read_sql_clean(os.path.join(etl_dir, "load_service_dimension.sql")))
    for threshold in ["<= 60", "<= 120", "<= 240", "< 30", "<= 50", "<= 70"]:
        if threshold not in svc_sql:
            print(f"  [FAIL] Dim_Service missing required category threshold '{threshold}'.")
            ok = False

    view_candidates = [
        os.path.join(REPO_DIR, "scripts", "with_partitions", "05_0_flat_table_view.sql"),
        os.path.join(REPO_DIR, "scripts", "without_partitions", "05_flat_table_view.sql"),
    ]
    view_path = next((p for p in view_candidates if os.path.isfile(p)), None)
    if not view_path:
        print("  [FAIL] FlatTable view DDL script not found under scripts/.")
        ok = False
    else:
        view_sql = strip_sql_comments(read_sql_clean(view_path))
        if not re.search(r"WITH\s+EmpHierarchy\s+AS", view_sql, re.IGNORECASE):
            print(f"  [FAIL] {os.path.basename(view_path)} missing recursive EmpHierarchy CTE.")
            ok = False

    conn = get_dw_connection("LaundryDW")
    cursor = conn.cursor()

    cursor.execute("SELECT SLA_Hours, IsCurrent FROM dbo.Dim_Client WHERE CustomerID = 1 ORDER BY Client_SK;")
    versions = cursor.fetchall()
    if [(v[0], v[1]) for v in versions] != [(6, "0"), (4, "1")]:
        print(f"  [FAIL] Hilton Gdansk SCD2 history mismatch: {versions}")
        ok = False

    cursor.execute("SELECT COUNT(*) FROM dbo.Fact_Washing_Operations WHERE AssociatedLostHours > 0;")
    if cursor.fetchone()[0] == 0:
        print("  [FAIL] Excel Maintenance_Log downtime hours not integrated.")
        ok = False

    cursor.close()
    conn.close()

    if ok:
        print("  [PASS] Point-in-time SCD2 joins, category thresholds, recursive CTE, and Excel downtime rules verified.")
    return ok