-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 05_staging_load.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: staging table for the raw CSV. Every column is text, so no row can be rejected.
-- The CSV is loaded with the SQL Developer Import Data wizard
-- (file: 2_Equipment_Maintenance_Failure.csv, header = yes, 10,000 rows).

---------------------------------------------------------------
-- 1. Staging table (column order = CSV column order)
---------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_equipment_readings PURGE';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

CREATE TABLE stg_equipment_readings (
  udi              VARCHAR2(100),   -- CSV: UDI
  product_id       VARCHAR2(100),   -- CSV: Product ID
  quality_type     VARCHAR2(100),   -- CSV: Type
  air_temp_k       VARCHAR2(100),   -- CSV: Air temperature [K]
  process_temp_k   VARCHAR2(100),   -- CSV: Process temperature [K]
  rotational_speed VARCHAR2(100),   -- CSV: Rotational speed [rpm]
  torque_nm        VARCHAR2(100),   -- CSV: Torque [Nm]
  tool_wear_min    VARCHAR2(100),   -- CSV: Tool wear [min]
  target           VARCHAR2(100),   -- CSV: Target
  failure_type     VARCHAR2(100)    -- CSV: Failure Type
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- 2. Import the CSV now with the wizard, then run the checks below
---------------------------------------------------------------

---------------------------------------------------------------
-- 3. Checks after the import
---------------------------------------------------------------
-- Expected: total_rows = 10000, distinct_udi = 10000, null_udi = 0
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT udi) AS distinct_udi,
       SUM(CASE WHEN udi IS NULL THEN 1 ELSE 0 END) AS null_udi
FROM stg_equipment_readings;

-- Expected: 339 rows with target = 1 and 9661 with target = 0
SELECT target, COUNT(*) AS rows_count
FROM stg_equipment_readings
GROUP BY target
ORDER BY target;

SELECT * FROM stg_equipment_readings WHERE ROWNUM <= 5;
