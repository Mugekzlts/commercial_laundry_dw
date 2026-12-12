# Verification of ETL Scripts Correctness (`LaundryDW`)

6-level automated verification suite validating SQL syntax, star schema indexes/constraints, credential security, data quality rules, SCD Type 2 / recursive hierarchy business requirements, and T1/T2 output row counts.

## Usage
From `etl_process_scripts/`:
```sh
python -m verification_of_etl_scripts_correctness

## Installation
pip install -r verification_of_etl_scripts_correctness/requirements.txt