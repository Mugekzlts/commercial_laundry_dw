USE LaundryDW;
GO

-- Table descriptions
EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Monthly date-partitioned fact table (partitioned on IntakeDate_SK via PS_IntakeDate_Monthly) storing commercial laundry washing cycle execution at the order-line batch grain (OrderLine_DD_PK). Integrates operational metrics from LaundryMaster (LAUNDRY_ORDER, ORDER_LINE) with equipment downtime logs from Operations_Manager.xlsx.',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE',  @level1name = N'Fact_Washing_Operations';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Corporate client dimension tracking customer profiles, industry sectors, billing agreements, and contractual SLA turnaround windows using Slowly Changing Dimension (SCD) Type 2 history (ValidFrom, ValidTo, IsCurrent).',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE',  @level1name = N'Dim_Client';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Staff dimension capturing order-registering operators and supervisors. Implements SCD Type 2 for role promotions and a self-referencing recursive hierarchy (Manager_SK -> Employee_SK) flattened via CTE in dbo.FlatTable.',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE',  @level1name = N'Dim_Employee';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Washing service program dimension defining standard cycle durations, target water temperatures, and analytical classification bands (ServiceCategory, DurationCategory, TemperatureCategory).',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE',  @level1name = N'Dim_Service';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Industrial washing and tunnel equipment dimension acting as the conformed integration bridge between relational order lines (LaundryMaster) and external maintenance logs (Operations_Manager.xlsx).',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE',  @level1name = N'Dim_Machine';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Calendar date dimension utilizing an integer Smart Key (YYYYMMDD) and explicit text descriptors to support multi-level time roll-ups (FullDate -> MonthName -> Quarter -> Year) and day-type slicing (Weekday, Weekend, Holiday).',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE',  @level1name = N'Dim_Date';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Time-of-day dimension at 1-minute resolution (00:00 to 23:59) independent of calendar date, grouping intake timestamps into operational shift windows (Morning, Afternoon, Evening, Night).',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE',  @level1name = N'Dim_Time';
GO

-- dbo.Fact_Washing_Operations columns
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Primary key and Degenerate Dimension (DD) uniquely identifying each washing order line (concatenated OrderNumber and ServiceID/LineID from LaundryMaster.ORDER_LINE).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'OrderLine_DD_PK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key referencing Dim_Date (Date_SK in YYYYMMDD format) representing the calendar date when the laundry batch arrived at the facility; also serves as the monthly partition key.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'IntakeDate_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key referencing Dim_Time (Time_SK in HHMM format) representing the exact hour and minute of order intake.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'IntakeTime_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key referencing the point-in-time SCD Type 2 version of the corporate client in Dim_Client active at IntakeTimestamp.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'Client_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key referencing the point-in-time SCD Type 2 version of the employee in Dim_Employee who registered the order.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'Employee_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key referencing Dim_Service identifying the washing program and temperature treatment applied to the order line.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'Service_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key referencing Dim_Machine identifying the physical washing machine used to execute the cycle.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'Machine_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Additive measure representing total laundry weight processed in kilograms (kg) for the order line.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'WeightProcessedKg';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Additive measure representing active machine running duration in minutes for the washing cycle.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'CycleDurationMinutes';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Additive quality-defect measure representing laundry weight (kg) that failed initial inspection and required secondary rewashing (0.00 if passed first time).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'RewashWeightKg';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Non-negative turnaround delay in minutes calculated as MAX(0, DATEDIFF(MINUTE, PromisedDelivery, ActualCompletion)); 0 indicates on-time or early delivery.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'TurnaroundDelayMinutes';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Cross-process semi-additive measure sourced from Operations_Manager.xlsx (Maintenance_Log), representing machine breakdown downtime hours recorded on the same MachineID and intake date (0.00 if no failure occurred).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Fact_Washing_Operations', @level2type = N'COLUMN', @level2name = N'AssociatedLostHours';
GO

-- dbo.Dim_Client columns
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Surrogate primary key uniquely identifying each SCD Type 2 historical version of a corporate client.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'Client_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Operational business key (CustomerID) sourced from LaundryMaster.CLIENT used for ETL lookup and lineage tracking.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'CustomerID';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Full legal or commercial name of the corporate client organization.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'Name';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Client industry classification (e.g., Healthcare, Hospitality, Food Service, Industrial) used for sector-level volume and delay analysis.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'IndustrySector';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Contractual invoicing arrangement (e.g., Monthly Invoice, Corporate Contract, Direct Billing).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'BillingType';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Contractually guaranteed turnaround window in hours; changes trigger a new SCD Type 2 row and determine Strict SLA (<=4h) vs. Standard SLA segmentation.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'SLA_Hours';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'SCD Type 2 effective start date from which this client version is valid.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'ValidFrom';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'SCD Type 2 effective end date until which this client version remained valid (9999-12-31 for active records).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'ValidTo';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'SCD Type 2 current-record indicator flag (''1'' = currently active version, ''0'' = expired historical version).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Client', @level2type = N'COLUMN', @level2name = N'IsCurrent';
GO

-- dbo.Dim_Employee columns
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Surrogate primary key uniquely identifying each SCD Type 2 historical version of an employee.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'Employee_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Operational business key (EmployeeID) sourced from LaundryMaster.EMPLOYEE.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'EmployeeID';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Employee given first name.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'FirstName';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Employee family last name.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'LastName';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Operational job role at the time of validity (e.g., Plant Director, Shift Supervisor, Laundry Operator, Senior Operator); promotions generate a new SCD Type 2 version.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'Role';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Self-referencing foreign key pointing to the direct supervisor''s Employee_SK in Dim_Employee (NULL for top-level Plant Director), enabling recursive management hierarchy traversal.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'Manager_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'SCD Type 2 effective start date from which this employee role/reporting version is valid.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'ValidFrom';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'SCD Type 2 effective end date until which this employee version remained valid (9999-12-31 for active records).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'ValidTo';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'SCD Type 2 current-record indicator flag (''1'' = currently active version, ''0'' = expired historical version).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Employee', @level2type = N'COLUMN', @level2name = N'IsCurrent';
GO

-- dbo.Dim_Service columns
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Surrogate primary key uniquely identifying each washing service program in the Data Warehouse.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'Service_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Operational business key (ServiceID) sourced from LaundryMaster.SERVICE_TYPE.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'ServiceID';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'High-level washing program category (e.g., Healthcare Linens, Hotel Bedding, Industrial Workwear, Delicate/Dry Clean).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'ServiceCategory';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Descriptive name of the specific washing program (e.g., Thermal Disinfection 90C, Intensive Soil Wash).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'ServiceName';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Target benchmark cycle duration in minutes defined for the washing program.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'StandardDurationMinutes';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Derived duration band calculated from StandardDurationMinutes: Quick Wash (0-60m), Standard Wash (61-120m), Deep Wash (121-240m), or Extended (>240m).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'DurationCategory';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Target washing water temperature in degrees Celsius (°C).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'TemperatureSetting';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Derived thermal treatment band calculated from TemperatureSetting: Cold (<30C), Warm (30-50C), Hot (51-70C), or Thermal Disinfection (>71C).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Service', @level2type = N'COLUMN', @level2name = N'TemperatureCategory';
GO

-- dbo.Dim_Machine columns
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Surrogate primary key uniquely identifying each physical washing machine in the Data Warehouse.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Machine', @level2type = N'COLUMN', @level2name = N'Machine_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Natural business key and physical asset tag (e.g., WM-01, WM-02) linking LaundryMaster.ORDER_LINE with Operations_Manager.xlsx (Maintenance_Log).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Machine', @level2type = N'COLUMN', @level2name = N'MachineID';
GO

-- dbo.Dim_Date columns
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Smart integer surrogate primary key formatted as YYYYMMDD (e.g., 20260115) enabling intuitive range partitioning and fast integer joins.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'Date_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Standard SQL DATE representation of the calendar day (YYYY-MM-DD).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'FullDate';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Numeric day of the month (1 to 31).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'Day';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Verbose English day-of-week name (Monday through Sunday) for human-readable BI reporting.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'DayName';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Numeric calendar month (1 to 12) used for chronological sorting.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'Month';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Verbose English calendar month name (January through December).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'MonthName';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Numeric calendar quarter (1 to 4).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'Quarter';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Four-digit calendar year (e.g., 2026).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'Year';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Operational day classification distinguishing regular working days from weekends and Polish public holidays (Allowed values: Weekday, Weekend, Holiday).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Date', @level2type = N'COLUMN', @level2name = N'DayCategory';
GO

-- dbo.Dim_Time columns
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Integer surrogate primary key formatted as HHMM (0 to 2359) representing a specific minute of the 24-hour day.', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Time', @level2type = N'COLUMN', @level2name = N'Time_SK';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Exact wall-clock time of day (HH:MM:00).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Time', @level2type = N'COLUMN', @level2name = N'FullTime';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Numeric hour of the day in 24-hour format (0 to 23).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Time', @level2type = N'COLUMN', @level2name = N'Hour';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Numeric minute within the hour (0 to 59).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Time', @level2type = N'COLUMN', @level2name = N'Minute';
EXEC sys.sp_addextendedproperty @name = N'MS_Description', @value = N'Operational shift window classification: Morning (06:00-11:59), Afternoon (12:00-17:59), Evening (18:00-23:59), or Night (00:00-05:59).', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'Dim_Time', @level2type = N'COLUMN', @level2name = N'TimeCategory';
GO