-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 01_trace_t1_set_based.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: SQL Trace of TRANSACTION 1 = one set-based INSERT of 300 inspection rows.
-- Run in a FRESH session (disconnect and reconnect jakes_admin_minehub first) so the trace file has its own name.
-- The data is rolled back at the end. The audit rows written by the trigger stay (autonomous transaction, by design).
-- Do not put a comment after an EXEC line: EXEC wraps the line in BEGIN ... END; and the comment would swallow END.

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'MH_T1';
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

INSERT INTO equipment_inspections
  (equipment_id, inspection_date, inspector_code, result_status,
   telemetry_temperature_c, rotational_speed_rpm, torque_nm, tool_wear_min)
SELECT (SELECT MIN(equipment_id) FROM equipment), DATE '2028-01-01' + LEVEL, 'TRACE-T1', 'PASSED', 40, 1500, 40, 10
FROM dual
CONNECT BY LEVEL <= 300;

SELECT COUNT(*) AS rows_inserted FROM equipment_inspections WHERE inspector_code = 'TRACE-T1';

ROLLBACK;
EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;

-- Check: inspections rolled back (0) and the audit rows written by the compound trigger (1 row, rows_affected = 300)
SELECT COUNT(*) AS rows_left FROM equipment_inspections WHERE inspector_code = 'TRACE-T1';
SELECT audit_id, db_user, operation, result, rows_affected, action_time
FROM dml_audit_log
WHERE table_name = 'EQUIPMENT_INSPECTIONS' AND operation = 'INSERT' AND rows_affected = 300
ORDER BY audit_id DESC FETCH FIRST 3 ROWS ONLY;

-- Where is the trace file?
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
