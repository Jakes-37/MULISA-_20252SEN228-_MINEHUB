-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 06_clean.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: clean stg_equipment_readings (text) into stg_equipment_clean (typed),
--          and record how many rows each step changes in stg_clean_log.

SET SERVEROUTPUT ON

---------------------------------------------------------------
-- 0. Start fresh (safe to re-run)
---------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_equipment_clean PURGE';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_clean_log PURGE';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

CREATE TABLE stg_clean_log (
  step_no      NUMBER,
  step_name    VARCHAR2(60),
  rows_before  NUMBER,
  rows_after   NUMBER,
  rows_changed NUMBER,
  note         VARCHAR2(200),
  logged_at    DATE DEFAULT SYSDATE
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- 1. Convert text to proper types (trim spaces and line breaks)
--    A value that cannot be converted becomes NULL (caught in step 3).
---------------------------------------------------------------
CREATE TABLE stg_equipment_clean TABLESPACE minehub_data AS
SELECT
  TO_NUMBER(udi DEFAULT NULL ON CONVERSION ERROR)                    AS udi,
  product_id                                                         AS product_id,
  quality_type                                                       AS quality_type,
  TO_NUMBER(air_temp_k DEFAULT NULL ON CONVERSION ERROR,
            '99999990.99', 'NLS_NUMERIC_CHARACTERS=''.,''')          AS air_temp_k,
  TO_NUMBER(process_temp_k DEFAULT NULL ON CONVERSION ERROR,
            '99999990.99', 'NLS_NUMERIC_CHARACTERS=''.,''')          AS process_temp_k,
  TO_NUMBER(rotational_speed DEFAULT NULL ON CONVERSION ERROR,
            '99999990.99', 'NLS_NUMERIC_CHARACTERS=''.,''')          AS rotational_speed_rpm,
  TO_NUMBER(torque_nm DEFAULT NULL ON CONVERSION ERROR,
            '99999990.99', 'NLS_NUMERIC_CHARACTERS=''.,''')          AS torque_nm,
  TO_NUMBER(tool_wear_min DEFAULT NULL ON CONVERSION ERROR,
            '99999990.99', 'NLS_NUMERIC_CHARACTERS=''.,''')          AS tool_wear_min,
  TO_NUMBER(target DEFAULT NULL ON CONVERSION ERROR)                 AS target,
  failure_type                                                       AS failure_type
FROM (
  SELECT
    TRIM(REPLACE(REPLACE(udi,              CHR(13)), CHR(10))) AS udi,
    TRIM(REPLACE(REPLACE(product_id,       CHR(13)), CHR(10))) AS product_id,
    TRIM(REPLACE(REPLACE(quality_type,     CHR(13)), CHR(10))) AS quality_type,
    TRIM(REPLACE(REPLACE(air_temp_k,       CHR(13)), CHR(10))) AS air_temp_k,
    TRIM(REPLACE(REPLACE(process_temp_k,   CHR(13)), CHR(10))) AS process_temp_k,
    TRIM(REPLACE(REPLACE(rotational_speed, CHR(13)), CHR(10))) AS rotational_speed,
    TRIM(REPLACE(REPLACE(torque_nm,        CHR(13)), CHR(10))) AS torque_nm,
    TRIM(REPLACE(REPLACE(tool_wear_min,    CHR(13)), CHR(10))) AS tool_wear_min,
    TRIM(REPLACE(REPLACE(target,           CHR(13)), CHR(10))) AS target,
    TRIM(REPLACE(REPLACE(failure_type,     CHR(13)), CHR(10))) AS failure_type
  FROM stg_equipment_readings
);

INSERT INTO stg_clean_log (step_no, step_name, rows_before, rows_after, rows_changed, note)
SELECT 1, 'Convert text to typed columns',
       (SELECT COUNT(*) FROM stg_equipment_readings),
       (SELECT COUNT(*) FROM stg_equipment_clean),
       (SELECT COUNT(*) FROM stg_equipment_clean
         WHERE udi IS NULL OR air_temp_k IS NULL OR process_temp_k IS NULL
            OR rotational_speed_rpm IS NULL OR torque_nm IS NULL
            OR tool_wear_min IS NULL OR target IS NULL),
       'rows_changed = rows with a value that could not be converted (NULL)'
FROM dual;
COMMIT;

---------------------------------------------------------------
-- 2. Standardise text values (case and spaces)
---------------------------------------------------------------
DECLARE
  v_before NUMBER;
  v_n      NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_before FROM stg_equipment_clean;

  UPDATE stg_equipment_clean
     SET quality_type = UPPER(quality_type),
         failure_type = INITCAP(failure_type)
   WHERE quality_type <> UPPER(quality_type)
      OR failure_type <> INITCAP(failure_type);
  v_n := SQL%ROWCOUNT;

  INSERT INTO stg_clean_log (step_no, step_name, rows_before, rows_after, rows_changed, note)
  VALUES (2, 'Standardise quality_type and failure_type', v_before, v_before, v_n,
          'UPPER for L/M/H, INITCAP for failure names');
  COMMIT;
END;
/

---------------------------------------------------------------
-- 3. Remove invalid rows (missing or impossible values)
---------------------------------------------------------------
DECLARE
  v_before NUMBER;
  v_after  NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_before FROM stg_equipment_clean;

  DELETE FROM stg_equipment_clean
   WHERE udi IS NULL
      OR product_id IS NULL
      OR quality_type IS NULL OR quality_type NOT IN ('L','M','H')
      OR air_temp_k IS NULL OR air_temp_k <= 0
      OR process_temp_k IS NULL OR process_temp_k <= 0
      OR rotational_speed_rpm IS NULL OR rotational_speed_rpm <= 0
      OR torque_nm IS NULL OR torque_nm < 0
      OR tool_wear_min IS NULL OR tool_wear_min < 0
      OR target IS NULL OR target NOT IN (0,1)
      OR failure_type IS NULL;

  SELECT COUNT(*) INTO v_after FROM stg_equipment_clean;

  INSERT INTO stg_clean_log (step_no, step_name, rows_before, rows_after, rows_changed, note)
  VALUES (3, 'Delete invalid or missing values', v_before, v_after, v_before - v_after,
          'Expected 0 for this CSV');
  COMMIT;
END;
/

---------------------------------------------------------------
-- 4. Remove duplicate UDI (keep one row per UDI)
---------------------------------------------------------------
DECLARE
  v_before NUMBER;
  v_after  NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_before FROM stg_equipment_clean;

  DELETE FROM stg_equipment_clean
   WHERE ROWID NOT IN (SELECT MIN(ROWID) FROM stg_equipment_clean GROUP BY udi);

  SELECT COUNT(*) INTO v_after FROM stg_equipment_clean;

  INSERT INTO stg_clean_log (step_no, step_name, rows_before, rows_after, rows_changed, note)
  VALUES (4, 'Delete duplicate UDI', v_before, v_after, v_before - v_after,
          'Expected 0 for this CSV');
  COMMIT;
END;
/

---------------------------------------------------------------
-- 5. Consistency check: target vs failure_type (report only, no delete)
---------------------------------------------------------------
INSERT INTO stg_clean_log (step_no, step_name, rows_before, rows_after, rows_changed, note)
SELECT 5, 'Check target vs failure_type',
       COUNT(*), COUNT(*),
       SUM(CASE WHEN (target = 1 AND failure_type = 'No Failure')
                  OR (target = 0 AND failure_type <> 'No Failure') THEN 1 ELSE 0 END),
       'Rows kept: rows_changed = rows where target and failure_type disagree'
FROM stg_equipment_clean;
COMMIT;

---------------------------------------------------------------
-- 6. Results 
---------------------------------------------------------------
SELECT step_no, step_name, rows_before, rows_after, rows_changed, note
FROM stg_clean_log
ORDER BY step_no;

SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT udi) AS distinct_udi,
       SUM(target) AS failures
FROM stg_equipment_clean;

SELECT failure_type, target, COUNT(*) AS rows_count
FROM stg_equipment_clean
GROUP BY failure_type, target
ORDER BY failure_type, target;

SELECT * FROM stg_equipment_clean WHERE ROWNUM <= 5;
