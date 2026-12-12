import os
import re
import sqlfluff
from utils.sql_parser import get_all_etl_sql_files, read_sql_clean, strip_sql_comments


def run() -> bool:
    sql_files = get_all_etl_sql_files()
    syntax_errors = []
    lint_warnings = []

    for path in sql_files:
        fname = os.path.basename(path)
        raw_sql = read_sql_clean(path)
        if not raw_sql.strip():
            syntax_errors.append(f"{fname}: Empty SQL file")
            continue

        batches = [b.strip() for b in re.split(r"(?im)^\s*GO\s*$", raw_sql) if b.strip()]
        for idx, batch in enumerate(batches, start=1):
            if not strip_sql_comments(batch).strip():
                continue
            results = sqlfluff.lint(batch, dialect="tsql")
            for issue in results:
                code = issue.get("code", "")
                desc = issue.get("description", "")
                line = issue.get("start_line_no", 0)
                if code.startswith("PRS"):
                    syntax_errors.append(f"{fname} (batch {idx}, line {line}) [{code}]: {desc}")
                elif code in {"AM04", "AL02", "RF02"}:
                    lint_warnings.append(f"{fname} (line {line}) [{code}]: {desc}")

    for w in lint_warnings[:10]:
        print(f"  [WARN] {w}")

    if syntax_errors:
        for err in syntax_errors:
            print(f"  [FAIL] {err}")
        return False

    print(f"  [PASS] SQLFluff T-SQL AST parser validated {len(sql_files)} SQL scripts (0 syntax errors, {len(lint_warnings)} style warnings).")
    return True