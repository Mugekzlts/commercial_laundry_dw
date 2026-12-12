import argparse
import os
import sys
import pandas as pd

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.append(os.path.join(BASE_DIR, "orchestration", "utils"))

from db_utils import execute_sql_file, get_connection, get_source_data_dir


def stage_excel_maintenance_log(cursor, mode: str):
    source_dir = get_source_data_dir()
    excel_file = "Operations_Manager_T1.xlsx" if mode == "initial" else "Operations_Manager_T2.xlsx"
    excel_path = os.path.join(source_dir, excel_file)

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
    cursor.fast_executemany = True
    cursor.executemany(
        """INSERT INTO dbo.stg_MaintenanceLog
           (LogID, MachineID, DowntimeTimestamp, LostHours, FailureReason)
           VALUES (?, ?, ?, ?, ?)""",
        maint_rows
    )
    print(f"    -> Staged {len(maint_rows)} maintenance rows from {excel_file}", flush=True)


def main():
    parser = argparse.ArgumentParser(description="Execute LaundryDW ETL Pipeline (Initial or Incremental)")
    parser.add_argument("--mode", choices=["initial", "incremental"], required=True)
    args = parser.parse_args()

    etl_dir = os.path.join(BASE_DIR, "etl")
    effective_date = "2026-01-01" if args.mode == "initial" else "2026-07-01"

    conn = get_connection(database="LaundryDW")
    cursor = conn.cursor()

    def run_step(filename: str):
        print(f"  [SQL] Executing {filename}...", flush=True)
        execute_sql_file(cursor, os.path.join(etl_dir, filename))

    print(f"=== STARTING 02_ETL | MODE: {args.mode.upper()} | EFFECTIVE DATE: {effective_date} ===", flush=True)

    # Step A: Verify link to LaundryMaster & extract staging tables
    run_step("create_link_to_data_source.sql")
    run_step("create_load_temporary_tables_from_data_sources.sql")

    cursor.execute("""
        MERGE dbo.etl_Control AS target
        USING (SELECT 'EffectiveDate' AS ParamName, ? AS ParamValue) AS src
        ON target.ParamName = src.ParamName
        WHEN MATCHED THEN UPDATE SET ParamValue = src.ParamValue
        WHEN NOT MATCHED THEN INSERT (ParamName, ParamValue) VALUES (src.ParamName, src.ParamValue);
    """, effective_date)

    stage_excel_maintenance_log(cursor, args.mode)

    # Step B: Date & Time Dimensions
    run_step("create_load_date_dimension.sql")
    run_step("create_load_time_dimension.sql")

    if args.mode == "initial":
        # INITIAL PIPELINE (Slide 8 - 9 Steps)
        run_step("disable_constraints_dimensions.sql")
        run_step("load_client_dimension.sql")
        run_step("load_employee_dimension.sql")
        run_step("load_service_dimension.sql")
        run_step("load_machine_dimension.sql")
        run_step("create_clustered_indexes_dimensions.sql")
        run_step("create_nonclustered_indexes_dimensions.sql")
        run_step("create_foreign_keys_dimensions.sql")
        run_step("enable_constraints_dimensions.sql")

        run_step("disable_constraints_facts.sql")
        run_step("load_washing_operations_fact.sql")
        run_step("create_clustered_columnstore_index_facts.sql")
        run_step("create_foreign_keys_facts.sql")
        run_step("create_nonclustered_indexes_facts.sql")
        run_step("enable_constraints_facts.sql")
    else:
        # INCREMENTAL PIPELINE (Slide 8 - 6 Steps + Dimension maintenance)
        run_step("disable_constraints_dimensions.sql")
        run_step("load_client_dimension.sql")
        run_step("load_employee_dimension.sql")
        run_step("load_service_dimension.sql")
        run_step("load_machine_dimension.sql")
        run_step("enable_constraints_dimensions.sql")

        run_step("disable_constraints_facts.sql")
        run_step("load_washing_operations_fact.sql")
        run_step("enable_constraints_facts.sql")

    # Step C: Materialize Flat Table & Clean Temporary Staging Tables (level_4 compliance)
    run_step("load_flat_table.sql")
    run_step("delete_temporary_tables.sql")

    cursor.close()
    conn.close()
    print(f"=== 02_ETL COMPLETED SUCCESSFULLY ({args.mode.upper()}) ===", flush=True)


if __name__ == "__main__":
    main()