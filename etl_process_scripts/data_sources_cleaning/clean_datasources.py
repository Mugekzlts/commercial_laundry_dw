import os
import sys

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.append(os.path.join(BASE_DIR, "orchestration", "utils"))

from db_utils import execute_sql_file, get_connection


def clean_datasources():
    sql_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "clean_database_laundrymaster.sql")
    conn = get_connection(database="master")
    cursor = conn.cursor()
    print("[CLEAN SOURCES] Cleaning LaundryMaster operational tables...", flush=True)
    execute_sql_file(cursor, sql_path)
    cursor.close()
    conn.close()
    print("[CLEAN SOURCES] LaundryMaster cleaned successfully.", flush=True)


if __name__ == "__main__":
    clean_datasources()