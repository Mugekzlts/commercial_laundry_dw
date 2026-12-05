import argparse
import os
import pandas as pd
import pyodbc
from config import SOURCE_DATA_DIR, get_connection_string

# Reporting hierarchy mapping for Task 2 employee records (Shift Supervisor -> Lead -> Operators)
DEFAULT_MANAGER_MAP = {
    3: None,  # Piotr Wisniewski (Shift Supervisor - top level)
    1: 3,     # Jan Kowalski (Machine Lead Operator -> Shift Supervisor)
    6: 3,     # Magdalena Lewandowska (QA Lead -> Shift Supervisor)
    4: 3,     # Katarzyna Wojcik (Intake Specialist -> Shift Supervisor)
    2: 1,     # Anna Nowak (Junior/Senior Operator -> Machine Lead)
    5: 1,     # Michal Kaminski (Senior Operator -> Machine Lead)
}


def execute_sql_file(cursor, sql_path: str):
    with open(sql_path, "r", encoding="utf-8") as f:
        script = f.read()

    batches = [b.strip() for b in script.split("\nGO") if b.strip()]
    for batch in batches:
        # Remove trailing standalone GO if present
        if batch.upper().endswith("\nGO"):
            batch = batch[:-3].strip()
        if batch:
            cursor.execute(batch)


def read_bulk_file(filepath: str) -> list[tuple]:
    rows = []
    with open(filepath, "r", encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\r\n")
            if line:
                rows.append(tuple(line.split("|")))
    return rows


def reset_dw_tables(cursor):
    print("[RESET] Clearing existing DW tables for clean initial load...")
    cursor.execute("DELETE FROM dbo.Fact_Washing_Operations;")
    cursor.execute("DELETE FROM dbo.Dim_Client;")
    cursor.execute("UPDATE dbo.Dim_Employee SET Manager_SK = NULL;")
    cursor.execute("DELETE FROM dbo.Dim_Employee;")
    cursor.execute("DELETE FROM dbo.Dim_Service;")
    cursor.execute("DELETE FROM dbo.Dim_Machine;")


def load_staging(cursor, mode: str):
    suffix = "t1" if mode == "initial" else "t2"
    orders_file = "laundry_order_t1.bulk" if mode == "initial" else "laundry_order_t2_new.bulk"
    lines_file = "order_line_t1.bulk" if mode == "initial" else "order_line_t2_new.bulk"
    excel_file = "Operations_Manager_T1.xlsx" if mode == "initial" else "Operations_Manager_T2.xlsx"

    cursor.fast_executemany = True

    # 1. Clients
    clients = read_bulk_file(os.path.join(SOURCE_DATA_DIR, f"client_{suffix}.bulk"))
    cursor.executemany(
        "INSERT INTO dbo.stg_Client (CustomerID, Name, IndustrySector, BillingType, SLA_Hours) VALUES (?, ?, ?, ?, ?)",
        [(int(r[0]), r[1], r[2], r[3], int(r[4])) for r in clients]
    )

    # 2. Employees (attach ManagerID if 4-column Task 2 file is provided)
    employees = read_bulk_file(os.path.join(SOURCE_DATA_DIR, f"employee_{suffix}.bulk"))
    emp_rows = []
    for r in employees:
        emp_id = int(r[0])
        mgr_id = int(r[4]) if len(r) > 4 and r[4] != "" else DEFAULT_MANAGER_MAP.get(emp_id)
        emp_rows.append((emp_id, r[1], r[2], r[3], mgr_id))
    cursor.executemany(
        "INSERT INTO dbo.stg_Employee (EmployeeID, FirstName, LastName, Role, ManagerID) VALUES (?, ?, ?, ?, ?)",
        emp_rows
    )

    # 3. Service Types
    services = read_bulk_file(os.path.join(SOURCE_DATA_DIR, f"service_type_{suffix}.bulk"))
    cursor.executemany(
        "INSERT INTO dbo.stg_ServiceType (ServiceID, ServiceName, Category, StandardDurationMinutes, TemperatureSetting) VALUES (?, ?, ?, ?, ?)",
        [(int(r[0]), r[1], r[2], int(r[3]), int(r[4])) for r in services]
    )

    # 4. Laundry Orders
    orders = read_bulk_file(os.path.join(SOURCE_DATA_DIR, orders_file))
    cursor.executemany(
        """INSERT INTO dbo.stg_LaundryOrder
           (OrderNumber, FK_Customer, FK_Employee, IntakeTimestamp, PromisedDelivery, ActualCompletion, OverallStatus, PaymentMethod)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?)""",
        [(r[0], int(r[1]), int(r[2]), r[3], r[4], r[5], r[6], r[7]) for r in orders]
    )

    # 5. Order Lines
    lines = read_bulk_file(os.path.join(SOURCE_DATA_DIR, lines_file))
    cursor.executemany(
        """INSERT INTO dbo.stg_OrderLine
           (FK_OrderNumber, FK_ServiceID, MachineID, WeightProcessedKg, CycleDurationMinutes, RewashWeightKg, InspectionStatus)
           VALUES (?, ?, ?, ?, ?, ?, ?)""",
        [(r[0], int(r[1]), r[2], float(r[3]), int(r[4]), float(r[5]), r[6]) for r in lines]
    )

    # 6. External Maintenance Log (Excel)
    excel_path = os.path.join(SOURCE_DATA_DIR, excel_file)
    df_maint = pd.read_excel(excel_path, sheet_name="Maintenance_Log")
    maint_rows = [
        (
            int(row["LogID"]),
            str(row["MachineID"]),
            pd.to_datetime(row["DowntimeTimestamp"]).strftime("%Y-%m-%d %H:%M:%S"),
            float(row["LostHours"]),
            str(row["FailureReason"])
        )
        for _, row in df_maint.iterrows()
    ]
    cursor.executemany(
        """INSERT INTO dbo.stg_MaintenanceLog
           (LogID, MachineID, DowntimeTimestamp, LostHours, FailureReason)
           VALUES (?, ?, ?, ?, ?)""",
        maint_rows
    )

    print(
        f"[EXTRACT] Staged {len(clients)} clients, {len(emp_rows)} employees, "
        f"{len(services)} services, {len(orders)} orders, {len(lines)} lines, "
        f"{len(maint_rows)} maintenance logs from {mode.upper()} snapshot."
    )


def main():
    parser = argparse.ArgumentParser(description="LaundryDW ETL Pipeline (Initial & Incremental)")
    parser.add_argument("--mode", choices=["initial", "incremental"], required=True, help="ETL snapshot mode")
    parser.add_argument("--reset-dw", action="store_true", help="Clear DW tables before initial load")
    args = parser.parse_args()

    base_dir = os.path.dirname(os.path.abspath(__file__))
    sql_dir = os.path.join(base_dir, "sql")
    effective_date = "2026-01-01" if args.mode == "initial" else "2026-07-01"

    conn = pyodbc.connect(get_connection_string(), autocommit=True)
    cursor = conn.cursor()

    print(f"=== STARTING ETL PIPELINE | MODE: {args.mode.upper()} | EFFECTIVE DATE: {effective_date} ===")

    if args.reset_dw:
        reset_dw_tables(cursor)

    # Step 1: Create Staging Tables & Set Control Parameter
    execute_sql_file(cursor, os.path.join(sql_dir, "00_create_staging.sql"))
    cursor.execute("""
        MERGE dbo.etl_Control AS target
        USING (SELECT 'EffectiveDate' AS ParamName, ? AS ParamValue) AS src
        ON target.ParamName = src.ParamName
        WHEN MATCHED THEN UPDATE SET ParamValue = src.ParamValue
        WHEN NOT MATCHED THEN INSERT (ParamName, ParamValue) VALUES (src.ParamName, src.ParamValue);
    """, effective_date)

    # Step 2: Populate Date & Time Dimensions
    execute_sql_file(cursor, os.path.join(sql_dir, "01_generate_date_time.sql"))

    # Step 3: Extract & Stage Source Data (SQL .bulk + Excel)
    load_staging(cursor, args.mode)

    # Step 4: Load Static & SCD Type 2 Dimensions
    execute_sql_file(cursor, os.path.join(sql_dir, "02_load_static_dimensions.sql"))
    execute_sql_file(cursor, os.path.join(sql_dir, "03_load_scd2_dimensions.sql"))

    # Step 5: Load Fact Table
    execute_sql_file(cursor, os.path.join(sql_dir, "04_load_fact.sql"))

    # Step 6: Refresh Materialized Flat Table
    execute_sql_file(cursor, os.path.join(sql_dir, "05_refresh_flat_table.sql"))

    cursor.close()
    conn.close()
    print(f"=== ETL PIPELINE COMPLETED SUCCESSFULLY ({args.mode.upper()}) ===")


if __name__ == "__main__":
    main()