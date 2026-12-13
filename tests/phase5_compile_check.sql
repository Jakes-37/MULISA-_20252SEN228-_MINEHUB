-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: phase5_compile_check.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: proof that every Phase V object compiled. Every status must be VALID and user_errors must be empty.

SELECT object_type, object_name, status
FROM user_objects
WHERE object_name IN ('PKG_MINEHUB','FN_GET_ENV_FACTOR','FN_INTERVAL_FOR_SCORE','FN_CALCULATE_RBI_SCORE',
                      'FN_IS_INSPECTION_DATE_VALID','SP_RECORD_INSPECTION','SP_SET_EQUIPMENT_STATUS',
                      'SP_REGISTER_INCIDENT','SP_PROCESS_OVERDUE_INSPECTIONS')
ORDER BY object_type, object_name;

-- Must return no rows
SELECT name, type, line, position, text FROM user_errors ORDER BY name, type, sequence;

-- Must return no rows (nothing INVALID)
SELECT object_type, object_name, status FROM user_objects WHERE status <> 'VALID';
