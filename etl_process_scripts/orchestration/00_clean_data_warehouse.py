import os
import sys

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.append(os.path.join(BASE_DIR, "orchestration", "utils"))

from db_utils import execute_sql_file, get_connection


def main():
    sql_path = os.path.join(BASE_DIR, "data_warehouse_cleaning", "clean_data_warehouse_data.sql")
    conn = get_connection(database="LaundryDW")
    cursor = conn.cursor()
    print("[00_CLEAN_DW] Resetting LaundryDW tables, indexes, and constraints...", flush=True)
    execute_sql_file(cursor, sql_path)
    cursor.close()
    conn.close()
    print("[00_CLEAN_DW] LaundryDW is clean and ready for initial ETL.", flush=True)


if __name__ == "__main__":
    main()