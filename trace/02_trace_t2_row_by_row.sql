-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 02_trace_t2_row_by_row.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: SQL Trace of TRANSACTION 2 = the same 300 rows inserted ONE AT A TIME in a PL/SQL loop.
-- Run in a FRESH session (disconnect and reconnect jakes_admin_minehub first).
-- Each INSERT is a separate statement, so the compound trigger fires 300 times and writes 300 audit rows.

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'MH_T2';
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

DECLARE
  v_equipment_id equipment.equipment_id%TYPE;
BEGIN
  SELECT MIN(equipment_id) INTO v_equipment_id FROM equipment;
  FOR i IN 1 .. 300 LOOP
    INSERT INTO equipment_inspections
      (equipment_id, inspection_date, inspector_code, result_status,
       telemetry_temperature_c, rotational_speed_rpm, torque_nm, tool_wear_min)
    VALUES
      (v_equipment_id, DATE '2028-01-01' + i, 'TRACE-T2', 'PASSED', 40, 1500, 40, 10);
  END LOOP;
END;
/

SELECT COUNT(*) AS rows_inserted FROM equipment_inspections WHERE inspector_code = 'TRACE-T2';

ROLLBACK;
EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;

SELECT COUNT(*) AS rows_left FROM equipment_inspections WHERE inspector_code = 'TRACE-T2';
SELECT COUNT(*) AS audit_rows_written, SUM(rows_affected) AS rows_in_audit
FROM dml_audit_log
WHERE table_name = 'EQUIPMENT_INSPECTIONS' AND operation = 'INSERT' AND rows_affected = 1
  AND action_time >= SYSTIMESTAMP - INTERVAL '30' MINUTE;

SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
