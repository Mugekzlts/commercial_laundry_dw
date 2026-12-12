# LaundryDW — Laundry Operations Data Warehouse & Semantic Layer

Implementation of the **Laundry Operations Data Warehouse** (`LaundryDW`) and **Cube Core** semantic layer using Docker Compose and SQL Server.

## Project Layout

- `docker-compose.yml`: SQL Server 2025 and Cube Core services configuration.
- `bulk/`: Sample CSV files for validation (SCD Type 2, recursive employee hierarchy, SLA delays, rewash, machine downtime, and MoM volume growth).
- `scripts/with_partitions/`: SQL scripts for the monthly date-partitioned warehouse (`Fact_Washing_Operations` partitioned on `IntakeDate_SK`) with a partition-aligned Clustered Columnstore Index.
- `scripts/without_partitions/`: SQL scripts for the non-partitioned warehouse.
- `cube/schema/`: Cube Core semantic model (`washing_operations.cube.yml`).
- `docs/`: Relational warehouse and semantic layer design documents.

## Getting Started

### Start Services
```sh
docker compose up -d

Connect to SQL Server at localhost,1433 (<your_db_user> / <your_db_password>, enable Trust server certificate in SSMS).
"Copy etl_process_scripts/.env.example to .env and fill in your own SQL username, password, and source folder path."

Initialize the Warehouse
Start with a fresh database and execute one of the two script sets in order:

Partitioned version (scripts/with_partitions/):

00_prepare_partitions.sql

01_0_create_tables.sql

01_01_fact_CCI_partitioned.sql

02_0_extended_properties.sql

03_0_bulk_load.sql

04_0_dimensions_constraints_and_indexes.sql

04_0_facts_constraints_and_indexes.sql

05_0_flat_table_view.sql (implements recursive CTE for Dim_Employee.Manager_SK)

06_0_flat_table.sql (materializes dbo.FLAT_TABLE)

Non-partitioned version (scripts/without_partitions/):

01_create_tables.sql

02_extended_properties.sql

03_bulk_load.sql

04_dimensions_constraints_and_indexes.sql

04_facts_constraints_and_indexes.sql

05_flat_table_view.sql

06_flat_table.sql

Explore the Semantic Layer
Open Cube Playground at http://localhost:4000. By default, WashingOperations queries dbo.FlatTable (nonmaterialized view). To switch to the physical table, change sql_table in cube/schema/washing_operations.cube.yml to dbo.FLAT_TABLE.

Stop Services
Bash
docker compose down

---

