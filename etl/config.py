import os
import pyodbc

# Path to Task 2 generated source files (.bulk and Operations_Manager_T1/T2.xlsx)
SOURCE_DATA_DIR = os.getenv(
    "LAUNDRY_SOURCE_DIR",
    r"C:\Users\mugek\Desktop\Gdansk\Data warehouses\Lab\week2\data_output"
)

DB_SERVER = os.getenv("DW_DB_SERVER", "localhost,1433")
DB_NAME = os.getenv("DW_DB_NAME", "LaundryDW")
DB_USER = os.getenv("DW_DB_USER", "sa")
DB_PASSWORD = os.getenv("DW_DB_PASSWORD", "Kaladin123@kaladin!")


def get_odbc_driver() -> str:
    installed = pyodbc.drivers()
    for preferred in ["ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"]:
        if preferred in installed:
            return preferred
    raise RuntimeError(f"No SQL Server ODBC driver found. Installed drivers: {installed}")


def get_connection_string(database: str = DB_NAME) -> str:
    driver = get_odbc_driver()
    return (
        f"DRIVER={{{driver}}};"
        f"SERVER={DB_SERVER};"
        f"DATABASE={database};"
        f"UID={DB_USER};"
        f"PWD={DB_PASSWORD};"
        "TrustServerCertificate=yes;"
    )