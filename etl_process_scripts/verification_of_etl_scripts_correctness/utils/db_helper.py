import os
import pyodbc
from dotenv import load_dotenv

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
load_dotenv(os.path.join(ROOT_DIR, ".env"))


def get_odbc_driver() -> str:
    installed = pyodbc.drivers()
    for preferred in ["ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"]:
        if preferred in installed:
            return preferred
    raise RuntimeError(f"No SQL Server ODBC driver found. Installed: {installed}")


def get_dw_connection(database: str | None = None) -> pyodbc.Connection:
    driver = get_odbc_driver()
    server = os.getenv("DW_DB_SERVER", "localhost,1433")
    user = os.getenv("DW_DB_USER")
    password = os.getenv("DW_DB_PASSWORD")
    db_name = database or os.getenv("TARGET_DB_NAME", "LaundryDW")

    if not user or not password:
        raise RuntimeError("DW_DB_USER and DW_DB_PASSWORD must be set in .env")

    conn_str = (
        f"DRIVER={{{driver}}};"
        f"SERVER={server};"
        f"DATABASE={db_name};"
        f"UID={user};"
        f"PWD={password};"
        "TrustServerCertificate=yes;"
    )
    return pyodbc.connect(conn_str, autocommit=True)