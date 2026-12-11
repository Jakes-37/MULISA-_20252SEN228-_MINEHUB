-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 05_staging_load.sql



-- 1. Staging table (no constraints on purpose)

CREATE TABLE stg_equipment_readings (
  udi              VARCHAR2(100),
  product_id       VARCHAR2(100),
  quality_type     VARCHAR2(100),
  air_temp_k       VARCHAR2(100),
  process_temp_k   VARCHAR2(100),
  rotational_speed VARCHAR2(100),
  torque_nm        VARCHAR2(100),
  tool_wear_min    VARCHAR2(100),
  target           VARCHAR2(100),
  failure_type     VARCHAR2(100)
) TABLESPACE minehub_data;


-- 2. Load the file with the Import Data wizard
-- 3. Checks after the load (take a screenshot of the result)

SELECT COUNT(*)                AS total_rows,
       COUNT(DISTINCT udi)     AS distinct_udi,
       COUNT(*) - COUNT(udi)   AS null_udi
FROM   stg_equipment_readings;


SELECT * FROM stg_equipment_readings WHERE ROWNUM <= 5;

-- Expected: 339 rows with target = 1
SELECT target, COUNT(*) AS rows_count
FROM   stg_equipment_readings
GROUP  BY target
ORDER  BY target;
