import ast
import os
import re
from dotenv import load_dotenv
from utils.sql_parser import ROOT_DIR, read_sql_clean, strip_sql_comments

load_dotenv(os.path.join(ROOT_DIR, ".env"))


def run() -> bool:
    ok = True
    warnings = []
    etl_dir = os.path.join(ROOT_DIR, "etl")

    for fname in sorted(os.listdir(etl_dir)):
        if not fname.endswith(".sql"):
            continue
        sql = strip_sql_comments(read_sql_clean(os.path.join(etl_dir, fname)))

        if re.search(r"\b(DROP|TRUNCATE)\s+TABLE\b.*?\b(Fact_Washing_Operations|Dim_Client|Dim_Employee)\b", sql, re.IGNORECASE):
            print(f"  [FAIL] {fname}: Forbidden DROP/TRUNCATE on Fact or SCD2 Dimension table.")
            ok = False

        if fname != "load_flat_table.sql" and re.search(r"\b(DROP|TRUNCATE)\s+TABLE\b.*?\bFLAT_TABLE\b", sql, re.IGNORECASE):
            print(f"  [FAIL] {fname}: FLAT_TABLE modification outside rebuild script.")
            ok = False
        if fname == "load_flat_table.sql" and re.search(r"\bDROP\s+TABLE\b.*?\bFLAT_TABLE\b", sql, re.IGNORECASE):
            warnings.append("load_flat_table.sql uses DROP TABLE instead of TRUNCATE TABLE on FLAT_TABLE.")

        if fname in {"load_client_dimension.sql", "load_employee_dimension.sql"}:
            for m in re.finditer(r"UPDATE\s+\w+\s+SET\s+(.*?)\s+FROM", sql, re.IGNORECASE | re.DOTALL):
                assigned_cols = re.findall(r"(?:\w+\.)?(\w+)\s*=", m.group(1))
                if "Manager_SK" in assigned_cols and fname == "load_employee_dimension.sql":
                    print("  [INFO] Dim_Employee updates Manager_SK for recursive hierarchy (documented exception).")
                allowed = {"ValidTo", "IsCurrent", "Manager_SK"}
                illegal = [c for c in assigned_cols if c not in allowed]
                if illegal:
                    print(f"  [FAIL] {fname}: Illegal SCD2 overwrite on columns {illegal}.")
                    ok = False

    orch_dir = os.path.join(ROOT_DIR, "orchestration")
    for fname in sorted(os.listdir(orch_dir)):
        if not fname.endswith(".py"):
            continue
        tree = ast.parse(read_sql_clean(os.path.join(orch_dir, fname)), filename=fname)
        for node in ast.walk(tree):
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "execute":
                if node.args and isinstance(node.args[0], ast.JoinedStr):
                    warnings.append(f"{fname} (line {node.lineno}): Dynamic f-string passed to cursor.execute().")

    forbidden_secrets = [re.compile(r"Kaladin123", re.IGNORECASE)]
    env_pw = os.getenv("DW_DB_PASSWORD", "")
    if len(env_pw) >= 6:
        forbidden_secrets.append(re.compile(re.escape(env_pw)))

    for dirpath, _, filenames in os.walk(ROOT_DIR):
        if "__pycache__" in dirpath or ".git" in dirpath:
            continue
        for fname in filenames:
            if fname in {".env", "check_security.py"}:
                continue
            if fname.endswith((".py", ".sql", ".md", ".txt")):
                txt = read_sql_clean(os.path.join(dirpath, fname))
                for pat in forbidden_secrets:
                    if pat.search(txt):
                        print(f"  [FAIL] Hardcoded secret found in {fname}")
                        ok = False

    db_user = os.getenv("DW_DB_USER", "")
    if db_user.lower() == "sa" or not db_user:
        print("  [FAIL] Dedicated non-sa ETL user required in .env")
        ok = False

    for w in warnings:
        print(f"  [WARN] {w}")

    if ok:
        print(f"  [PASS] Table operation guards, SCD2 update restrictions, and credential isolation ('{db_user}') verified ({len(warnings)} warnings).")
    return ok