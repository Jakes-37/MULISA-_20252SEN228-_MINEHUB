-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: audit_log_queries.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: audit log queries for Phase VI (every attempt, allowed or denied, with the user's name).

-- 1. Latest 30 attempts
SELECT audit_id, db_user, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_time,
       table_name, operation, result, rows_affected, reason
FROM dml_audit_log
ORDER BY audit_id DESC
FETCH FIRST 30 ROWS ONLY;

-- 2. Denied attempts only
SELECT audit_id, db_user, action_time, table_name, operation, reason
FROM dml_audit_log
WHERE result = 'DENIED'
ORDER BY audit_id;

-- 3. Allowed and denied per user
SELECT db_user, result, COUNT(*) AS attempts
FROM dml_audit_log
GROUP BY db_user, result
ORDER BY db_user, result;

-- 4. Attempts per table and operation
SELECT table_name, operation, result, COUNT(*) AS attempts
FROM dml_audit_log
GROUP BY table_name, operation, result
ORDER BY table_name, operation, result;

-- 5. Denied reasons (weekday against holiday)
SELECT CASE WHEN reason LIKE 'Public holiday%' THEN 'Public holiday' ELSE reason END AS denial_reason,
       COUNT(*) AS attempts
FROM dml_audit_log
WHERE result = 'DENIED'
GROUP BY CASE WHEN reason LIKE 'Public holiday%' THEN 'Public holiday' ELSE reason END;

-- 6. Rows changed by allowed compound-trigger statements (EQUIPMENT_INSPECTIONS)
SELECT audit_id, db_user, operation, rows_affected, action_time
FROM dml_audit_log
WHERE table_name = 'EQUIPMENT_INSPECTIONS' AND result = 'ALLOWED'
ORDER BY audit_id;

-- 7. Attempts by one user (change the name)
SELECT * FROM dml_audit_log WHERE db_user = 'MH_EMPLOYEE' ORDER BY audit_id;
