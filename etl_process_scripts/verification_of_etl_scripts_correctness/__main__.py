import os
import sys

# Ensure the verification package directory is on sys.path so level_* and utils resolve cleanly
PKG_DIR = os.path.dirname(os.path.abspath(__file__))
if PKG_DIR not in sys.path:
    sys.path.insert(0, PKG_DIR)

from level_1_sql_syntax_correctness import check_syntax
from level_2_schema import check_schema_and_indexes
from level_3_security import check_security
from level_4_data_warehouse_data_quality_rules_compliance import check_data_quality
from level_5_compliance_with_business_requirements_and_assumptions import check_business_rules
from level_6_output_correctness import check_outputs


def main():
    levels = [
        ("Level 1 — SQL Syntax Correctness", check_syntax.run),
        ("Level 2 — Schema, Indexes & Trusted Constraints", check_schema_and_indexes.run),
        ("Level 3 — Security & Credential Isolation", check_security.run),
        ("Level 4 — Data Warehouse Data Quality Rules", check_data_quality.run),
        ("Level 5 — Business Requirements & SCD2 Compliance", check_business_rules.run),
        ("Level 6 — Output Row Counts & Fact/Flat Parity", check_outputs.run),
    ]

    print("=== RUNNING 6-LEVEL ETL VERIFICATION SUITE ===")
    all_passed = True
    for title, fn in levels:
        print(f"\n[{title}]")
        if not fn():
            all_passed = False

    print("\n==============================================")
    if all_passed:
        print("RESULT: ALL 6 VERIFICATION LEVELS PASSED.")
        sys.exit(0)
    else:
        print("RESULT: ONE OR MORE VERIFICATION LEVELS FAILED.")
        sys.exit(1)


if __name__ == "__main__":
    main()