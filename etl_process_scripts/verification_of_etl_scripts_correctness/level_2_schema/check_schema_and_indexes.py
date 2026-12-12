import os
import re
from utils.db_helper import get_dw_connection
from utils.sql_parser import REPO_DIR, ROOT_DIR, read_sql_clean, strip_sql_comments


def extract_create_table_columns(sql: str) -> dict[str, set[str]]:
    catalog: dict[str, set[str]] = {}
    header_re = re.compile(
        r"CREATE\s+TABLE\s+(?:\[?dbo\]?\.)?\[?(\w+)\]?\s*\(",
        re.IGNORECASE,
    )
    for m in header_re.finditer(sql):
        tbl = m.group(1)
        start = m.end()
        depth = 1
        i = start
        while i < len(sql) and depth > 0:
            if sql[i] == "(":
                depth += 1
            elif sql[i] == ")":
                depth -= 1
            i += 1
        if depth != 0:
            continue
        body = sql[start : i - 1]

        parts = []
        buf = []
        pdepth = 0
        for ch in body:
            if ch == "(":
                pdepth += 1
                buf.append(ch)
            elif ch == ")":
                pdepth -= 1
                buf.append(ch)
            elif ch == "," and pdepth == 0:
                parts.append("".join(buf))
                buf = []
            else:
                buf.append(ch)
        if buf:
            parts.append("".join(buf))

        cols = set()
        for part in parts:
            tokens = part.strip().split()
            if not tokens:
                continue
            col = tokens[0].strip("[]")
            if col.upper() not in {"CONSTRAINT", "PRIMARY", "FOREIGN", "UNIQUE", "CHECK", "INDEX"}:
                cols.add(col)
        catalog.setdefault(tbl, set()).update(cols)
    return catalog


def build_static_schema_catalog() -> tuple[dict[str, set[str]], list[str]]:
    catalog: dict[str, set[str]] = {}
    loaded_files: list[str] = []
    ddl_candidates = [
        os.path.join(REPO_DIR, "scripts", "with_partitions", "01_0_create_tables.sql"),
        os.path.join(REPO_DIR, "scripts", "without_partitions", "01_create_tables.sql"),
        os.path.join(ROOT_DIR, "load_data_into_datasources", "01_create_data_sources.sql"),
        os.path.join(ROOT_DIR, "etl", "create_load_temporary_tables_from_data_sources.sql"),
        os.path.join(ROOT_DIR, "etl", "load_flat_table.sql"),
    ]

    select_into_re = re.compile(
        r"SELECT\s+(.*?)\s+INTO\s+(?:\[?dbo\]?\.)?\[?(\w+)\]?\s+FROM",
        re.IGNORECASE | re.DOTALL,
    )

    for path in ddl_candidates:
        if not os.path.isfile(path):
            continue
        loaded_files.append(os.path.basename(path))
        sql = strip_sql_comments(read_sql_clean(path))

        for tbl, cols in extract_create_table_columns(sql).items():
            catalog.setdefault(tbl, set()).update(cols)

        for m in select_into_re.finditer(sql):
            cols_part = m.group(1)
            tbl = m.group(2)
            cols = set()
            for item in cols_part.split(","):
                item = item.strip()
                if item == "*":
                    continue
                cols.add(item.split(".")[-1].split()[-1].strip("[]"))
            catalog.setdefault(tbl, set()).update(cols)

    return catalog, loaded_files


def run() -> bool:
    ok = True
    catalog, loaded_files = build_static_schema_catalog()

    if not catalog:
        print("  [FAIL] Static DDL catalog is empty — check DDL script paths.")
        return False

    etl_dir = os.path.join(ROOT_DIR, "etl")
    insert_re = re.compile(
        r"INSERT\s+INTO\s+(?:\[?dbo\]?\.)?\[?(\w+)\]?\s*\((.*?)\)",
        re.IGNORECASE | re.DOTALL,
    )

    checked_targets = 0
    for fname in sorted(os.listdir(etl_dir)):
        if not fname.endswith(".sql"):
            continue
        sql = strip_sql_comments(read_sql_clean(os.path.join(etl_dir, fname)))
        for m in insert_re.finditer(sql):
            tbl = m.group(1)
            cols = [c.strip().strip("[]") for c in m.group(2).split(",") if c.strip()]
            checked_targets += 1
            if tbl not in catalog:
                print(f"  [FAIL] {fname}: Target table '{tbl}' not found in DDL catalog (sources: {loaded_files}).")
                ok = False
                continue
            if catalog[tbl]:
                missing_cols = [c for c in cols if c not in catalog[tbl]]
                if missing_cols:
                    print(f"  [FAIL] {fname}: Columns {missing_cols} missing in '{tbl}' catalog.")
                    ok = False

    conn = get_dw_connection("LaundryDW")
    cursor = conn.cursor()

    cursor.execute("""
        SELECT COUNT(*) FROM sys.indexes
        WHERE type_desc = 'CLUSTERED COLUMNSTORE'
          AND OBJECT_NAME(object_id) IN ('Fact_Washing_Operations', 'FLAT_TABLE');
    """)
    if cursor.fetchone()[0] < 2:
        print("  [FAIL] Missing Clustered Columnstore Index on Fact_Washing_Operations or FLAT_TABLE.")
        ok = False

    cursor.execute("""
        SELECT COUNT(*) FROM sys.indexes
        WHERE object_id = OBJECT_ID('dbo.Fact_Washing_Operations')
          AND name LIKE 'IX_Fact_%' AND is_disabled = 0;
    """)
    if cursor.fetchone()[0] < 6:
        print("  [FAIL] Expected 6 enabled Fact FK Non-Clustered Indexes.")
        ok = False

    cursor.execute("SELECT COUNT(*) FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1;")
    if cursor.fetchone()[0] > 0:
        print("  [FAIL] Untrusted or disabled foreign keys detected.")
        ok = False

    cursor.close()
    conn.close()

    if ok:
        print(f"  [PASS] Static DDL catalog ({len(catalog)} tables from {len(loaded_files)} DDL files, {checked_targets} INSERT targets) & live indexes/trusted FKs verified.")
    return ok