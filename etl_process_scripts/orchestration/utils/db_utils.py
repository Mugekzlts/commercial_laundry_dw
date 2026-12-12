import os
import pyodbc
from dotenv import load_dotenv

BASE_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
load_dotenv(os.path.join(BASE_DIR, ".env"))


def get_env_required(key: str, default: str | None = None) -> str:
    val = os.getenv(key, default)
    if not val:
        raise RuntimeError(f"Missing required environment variable: {key}. Check your .env file.")
    return val


def get_source_data_dir() -> str:
    return get_env_required(
        "LAUNDRY_SOURCE_DIR",
        r"C:\Users\mugek\Desktop\Gdansk\Data warehouses\Lab\week2\data_output"
    )


def get_odbc_driver() -> str:
    installed = pyodbc.drivers()
    for preferred in ["ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"]:
        if preferred in installed:
            return preferred
    raise RuntimeError(f"No SQL Server ODBC driver found. Installed: {installed}")


def get_connection(database: str | None = None, autocommit: bool = True) -> pyodbc.Connection:
    driver = get_odbc_driver()
    server = get_env_required("DW_DB_SERVER", "localhost,1433")
    user = get_env_required("DW_DB_USER", "sa")
    password = get_env_required("DW_DB_PASSWORD")
    db_name = database or get_env_required("TARGET_DB_NAME", "LaundryDW")

    conn_str = (
        f"DRIVER={{{driver}}};"
        f"SERVER={server};"
        f"DATABASE={db_name};"
        f"UID={user};"
        f"PWD={password};"
        "TrustServerCertificate=yes;"
    )
    conn = pyodbc.connect(conn_str, autocommit=autocommit)
    conn.cursor().execute("SET LOCK_TIMEOUT 10000;")
    return conn


def execute_sql_file(cursor: pyodbc.Cursor, sql_path: str) -> None:
    with open(sql_path, "r", encoding="utf-8-sig") as f:
        script = f.read()

    batches = []
    current = []
    for line in script.splitlines():
        if line.strip().upper() == "GO":
            if current:
                batches.append("\n".join(current))
                current = []
        else:
            current.append(line)
    if current:
        batches.append("\n".join(current))

    for batch in batches:
        cleaned = batch.strip()
        if cleaned:
            cursor.execute(cleaned)