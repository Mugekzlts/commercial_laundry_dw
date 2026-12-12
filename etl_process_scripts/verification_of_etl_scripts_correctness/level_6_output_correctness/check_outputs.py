import os
import subprocess
import sys
from utils.db_helper import get_dw_connection
from utils.sql_parser import ROOT_DIR


def check_row_counts_and_boundaries(cursor) -> bool:
    ok = True
    expected_counts = {
        "Dim_Date": 365,
        "Dim_Time": 1440,
        "Dim_Client": 11,
        "Dim_Employee": 6,
        "Dim_Service": 6,
        "Dim_Machine": 6,
        "Fact_Washing_Operations": 104752,
        "FLAT_TABLE": 104752,
    }
    for table, expected in expected_counts.items():
        cursor.execute(f"SELECT COUNT(*) FROM dbo.{table};")
        actual = cursor.fetchone()[0]
        if actual != expected:
            print(f"  [FAIL] {table}: expected {expected:,} rows, got {actual:,}")
            ok = False

    cursor.execute("""
        SELECT c.SLA_Hours, c.IsCurrent, COUNT(*)
        FROM dbo.Fact_Washing_Operations f
        JOIN dbo.Dim_Client c ON f.Client_SK = c.Client_SK
        WHERE c.CustomerID = 1
        GROUP BY c.SLA_Hours, c.IsCurrent
        ORDER BY c.SLA_Hours DESC;
    """)
    split_rows = cursor.fetchall()
    if len(split_rows) != 2 or split_rows[0][0] != 6 or split_rows[1][0] != 4:
        print(f"  [FAIL] SCD2 temporal fact split failed for CustomerID=1: {split_rows}")
        ok = False

    cursor.execute("""
        SELECT COUNT(*) FROM dbo.Dim_Service
        WHERE (StandardDurationMinutes <= 60 AND DurationCategory <> 'Quick Wash (0-60m)')
           OR (StandardDurationMinutes BETWEEN 61 AND 120 AND DurationCategory <> 'Standard Wash (61-120m)')
           OR (TemperatureSetting < 30 AND TemperatureCategory <> 'Cold (<30C)')
           OR (TemperatureSetting BETWEEN 30 AND 50 AND TemperatureCategory <> 'Warm (30-50C)')
           OR (TemperatureSetting BETWEEN 51 AND 70 AND TemperatureCategory <> 'Hot (51-70C)')
           OR (TemperatureSetting > 70 AND TemperatureCategory <> 'Thermal Disinfection (>71C)');
    """)
    if cursor.fetchone()[0] > 0:
        print("  [FAIL] Dim_Service boundary categorization mismatch.")
        ok = False

    cursor.execute("SELECT SUM(WeightProcessedKg), SUM(RewashWeightKg), SUM(AssociatedLostHours) FROM dbo.Fact_Washing_Operations;")
    fact_sums = cursor.fetchone()
    cursor.execute("SELECT SUM(WeightProcessedKg), SUM(RewashWeightKg), SUM(AssociatedLostHours) FROM dbo.FLAT_TABLE;")
    flat_sums = cursor.fetchone()
    if fact_sums != flat_sums:
        print(f"  [FAIL] Fact vs FLAT_TABLE measure parity mismatch: {fact_sums} != {flat_sums}")
        ok = False

    return ok


def run() -> bool:
    conn = get_dw_connection("LaundryDW")
    cursor = conn.cursor()

    if not check_row_counts_and_boundaries(cursor):
        cursor.close()
        conn.close()
        return False

    etl_script = os.path.join(ROOT_DIR, "orchestration", "02_ETL.py")
    res = subprocess.run([sys.executable, etl_script, "--mode", "incremental"], capture_output=True, text=True)
    if res.returncode != 0:
        print(f"  [FAIL] Incremental replay failed: {res.stderr}")
        cursor.close()
        conn.close()
        return False

    if not check_row_counts_and_boundaries(cursor):
        print("  [FAIL] Idempotency check failed after T2 replay (duplicates introduced).")
        cursor.close()
        conn.close()
        return False

    cursor.close()
    conn.close()
    print("  [PASS] Exact row counts (104,752), SCD2 & category boundaries, Fact/Flat parity, and T2 Replay idempotency verified.")
    return True