import argparse
import os
import sys

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.append(os.path.join(BASE_DIR, "orchestration", "utils"))

from db_utils import execute_sql_file, get_connection, get_source_data_dir

DEFAULT_MANAGER_MAP = {
    1: None,  # Jan Kowalski (Root supervisor)
    2: 1,
    3: 1,
    4: 1,
    5: 1,
    6: 1,
}


def read_bulk_file(filepath: str) -> list[tuple]:
    rows = []
    with open(filepath, "r", encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\r\n")
            if line:
                rows.append(tuple(line.split("|")))
    return rows


def insert_in_batches(cursor, sql: str, rows: list[tuple], label: str, batch_size: int = 10000):
    total = len(rows)
    for start in range(0, total, batch_size):
        chunk = rows[start:start + batch_size]
        cursor.executemany(sql, chunk)
        print(f"    -> {label}: {min(start + batch_size, total):,}/{total:,} rows", flush=True)


def main():
    parser = argparse.ArgumentParser(description="Load T1 or T2 snapshot into source database LaundryMaster")
    parser.add_argument("--mode", choices=["initial", "incremental"], required=True)
    args = parser.parse_args()

    source_dir = get_source_data_dir()
    suffix = "t1" if args.mode == "initial" else "t2"
    orders_file = "laundry_order_t1.bulk" if args.mode == "initial" else "laundry_order_t2_new.bulk"
    lines_file = "order_line_t1.bulk" if args.mode == "initial" else "order_line_t2_new.bulk"

    if args.mode == "initial":
        conn_master = get_connection(database="master")
        cur_master = conn_master.cursor()
        schema_sql = os.path.join(BASE_DIR, "load_data_into_datasources", "create_schema_laundrymaster.sql")
        print("[01_LOAD_SOURCES] Creating LaundryMaster source schema...", flush=True)
        execute_sql_file(cur_master, schema_sql)
        cur_master.close()
        conn_master.close()

    conn = get_connection(database="LaundryMaster")
    cursor = conn.cursor()
    cursor.fast_executemany = True

    print(f"[01_LOAD_SOURCES] Loading {args.mode.upper()} snapshot into LaundryMaster...", flush=True)

    # 1. Upsert CLIENT
    clients = read_bulk_file(os.path.join(source_dir, f"client_{suffix}.bulk"))
    for r in clients:
        cid, name, sector, billing, sla = int(r[0]), r[1], r[2], r[3], int(r[4])
        cursor.execute("""
            MERGE dbo.CLIENT AS target
            USING (SELECT ? AS CustomerID, ? AS Name, ? AS IndustrySector, ? AS BillingType, ? AS SLA_Hours) AS src
            ON target.CustomerID = src.CustomerID
            WHEN MATCHED THEN
                UPDATE SET Name = src.Name, IndustrySector = src.IndustrySector, BillingType = src.BillingType, SLA_Hours = src.SLA_Hours
            WHEN NOT MATCHED THEN
                INSERT (CustomerID, Name, IndustrySector, BillingType, SLA_Hours)
                VALUES (src.CustomerID, src.Name, src.IndustrySector, src.BillingType, src.SLA_Hours);
        """, (cid, name, sector, billing, sla))
    print(f"    -> CLIENT synced: {len(clients)} records", flush=True)

    # 2. Upsert EMPLOYEE (insert without ManagerID first, then update ManagerID)
    employees = read_bulk_file(os.path.join(source_dir, f"employee_{suffix}.bulk"))
    emp_parsed = []
    for r in employees:
        emp_id = int(r[0])
        mgr_id = (int(r[4]) if r[4] != "" else None) if len(r) > 4 else DEFAULT_MANAGER_MAP.get(emp_id)
        emp_parsed.append((emp_id, r[1], r[2], r[3], mgr_id))

    for emp_id, fname, lname, role, _ in emp_parsed:
        cursor.execute("""
            MERGE dbo.EMPLOYEE AS target
            USING (SELECT ? AS EmployeeID, ? AS FirstName, ? AS LastName, ? AS Role) AS src
            ON target.EmployeeID = src.EmployeeID
            WHEN MATCHED THEN
                UPDATE SET FirstName = src.FirstName, LastName = src.LastName, Role = src.Role
            WHEN NOT MATCHED THEN
                INSERT (EmployeeID, FirstName, LastName, Role, ManagerID)
                VALUES (src.EmployeeID, src.FirstName, src.LastName, src.Role, NULL);
        """, (emp_id, fname, lname, role))

    for emp_id, _, _, _, mgr_id in emp_parsed:
        cursor.execute("UPDATE dbo.EMPLOYEE SET ManagerID = ? WHERE EmployeeID = ?;", (mgr_id, emp_id))
    print(f"    -> EMPLOYEE synced: {len(emp_parsed)} records", flush=True)

    # 3. Upsert SERVICE_TYPE
    services = read_bulk_file(os.path.join(source_dir, f"service_type_{suffix}.bulk"))
    for r in services:
        sid, sname, cat, dur, temp = int(r[0]), r[1], r[2], int(r[3]), int(r[4])
        cursor.execute("""
            MERGE dbo.SERVICE_TYPE AS target
            USING (SELECT ? AS ServiceID, ? AS ServiceName, ? AS Category, ? AS StandardDurationMinutes, ? AS TemperatureSetting) AS src
            ON target.ServiceID = src.ServiceID
            WHEN MATCHED THEN
                UPDATE SET ServiceName = src.ServiceName, Category = src.Category,
                           StandardDurationMinutes = src.StandardDurationMinutes, TemperatureSetting = src.TemperatureSetting
            WHEN NOT MATCHED THEN
                INSERT (ServiceID, ServiceName, Category, StandardDurationMinutes, TemperatureSetting)
                VALUES (src.ServiceID, src.ServiceName, src.Category, src.StandardDurationMinutes, src.TemperatureSetting);
        """, (sid, sname, cat, dur, temp))
    print(f"    -> SERVICE_TYPE synced: {len(services)} records", flush=True)

    # 4. Insert LAUNDRY_ORDER
    orders = read_bulk_file(os.path.join(source_dir, orders_file))
    insert_in_batches(
        cursor,
        """INSERT INTO dbo.LAUNDRY_ORDER
           (OrderNumber, FK_Customer, FK_Employee, IntakeTimestamp, PromisedDelivery, ActualCompletion, OverallStatus, PaymentMethod)
           SELECT ?, ?, ?, ?, ?, ?, ?, ?
           WHERE NOT EXISTS (SELECT 1 FROM dbo.LAUNDRY_ORDER WHERE OrderNumber = ?)""",
        [(r[0], int(r[1]), int(r[2]), r[3], r[4], r[5], r[6], r[7], r[0]) for r in orders],
        "LAUNDRY_ORDER"
    )

    # 5. Insert ORDER_LINE
    lines = read_bulk_file(os.path.join(source_dir, lines_file))
    insert_in_batches(
        cursor,
        """INSERT INTO dbo.ORDER_LINE
           (FK_OrderNumber, FK_ServiceID, MachineID, WeightProcessedKg, CycleDurationMinutes, RewashWeightKg, InspectionStatus)
           SELECT ?, ?, ?, ?, ?, ?, ?
           WHERE NOT EXISTS (SELECT 1 FROM dbo.ORDER_LINE WHERE FK_OrderNumber = ? AND FK_ServiceID = ?)""",
        [(r[0], int(r[1]), r[2], float(r[3]), int(r[4]), float(r[5]), r[6], r[0], int(r[1])) for r in lines],
        "ORDER_LINE"
    )

    cursor.close()
    conn.close()
    print(f"[01_LOAD_SOURCES] {args.mode.upper()} source load completed.", flush=True)


if __name__ == "__main__":
    main()