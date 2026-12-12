import os
import re

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REPO_DIR = os.path.dirname(ROOT_DIR)


def read_sql_clean(path: str) -> str:
    with open(path, "r", encoding="utf-8-sig") as f:
        return f.read()


def strip_sql_comments(sql: str) -> str:
    sql = re.sub(r"/\*.*?\*/", " ", sql, flags=re.DOTALL)
    sql = re.sub(r"--[^\r\n]*", " ", sql)
    return sql


def get_all_etl_sql_files() -> list[str]:
    folders = [
        os.path.join(ROOT_DIR, "load_data_into_datasources"),
        os.path.join(ROOT_DIR, "data_sources_cleaning"),
        os.path.join(ROOT_DIR, "data_warehouse_cleaning"),
        os.path.join(ROOT_DIR, "etl"),
    ]
    files = []
    for folder in folders:
        if os.path.isdir(folder):
            for fname in sorted(os.listdir(folder)):
                if fname.endswith(".sql"):
                    files.append(os.path.join(folder, fname))
    return files