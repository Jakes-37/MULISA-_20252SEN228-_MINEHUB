-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 10_validation.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: validate the loaded data (Task 10).

SET LINESIZE 200
SET PAGESIZE 100

---------------------------------------------------------------
-- 1. Row counts: staging vs tables
---------------------------------------------------------------
SELECT 'stg_equipment_readings (raw CSV)' AS source_or_table, COUNT(*) AS rows_count FROM stg_equipment_readings UNION ALL
SELECT 'stg_equipment_clean',                COUNT(*) FROM stg_equipment_clean UNION ALL
SELECT 'equipment_inspections',              COUNT(*) FROM equipment_inspections UNION ALL
SELECT 'equipment (machines)',               COUNT(*) FROM equipment UNION ALL
SELECT 'mines (synthetic)',                  COUNT(*) FROM mines UNION ALL
SELECT 'safety_incidents (synthetic)',       COUNT(*) FROM safety_incidents UNION ALL
SELECT 'grafana_alert_logs',                 COUNT(*) FROM grafana_alert_logs;

-- Difference between staging and inspections: expected 0
SELECT (SELECT COUNT(*) FROM stg_equipment_clean) - (SELECT COUNT(*) FROM equipment_inspections) AS staging_minus_inspections
FROM dual;

-- Explanation of the other differences:
--   10,000 staged rows become 10,000 inspections (1 to 1, source_udi = UDI).
--   They are also grouped into 200 machines (50 readings each), so EQUIPMENT has 200 rows.
--   MINES, SAFETY_INCIDENTS and GRAFANA_ALERT_LOGS are synthetic: not in the CSV.

-- Failures in the source vs critical inspections: both must be 339
SELECT (SELECT COUNT(*) FROM stg_equipment_clean WHERE target = 1)                   AS source_failures,
       (SELECT COUNT(*) FROM equipment_inspections WHERE result_status = 'CRITICAL_FAIL') AS critical_inspections
FROM dual;

-- Every staged UDI was loaded exactly once: expected 0 and 0
SELECT (SELECT COUNT(*) FROM stg_equipment_clean c
         WHERE NOT EXISTS (SELECT 1 FROM equipment_inspections i WHERE i.source_udi = c.udi)) AS udi_not_loaded,
       (SELECT COUNT(*) - COUNT(DISTINCT source_udi) FROM equipment_inspections)              AS duplicate_udi
FROM dual;

---------------------------------------------------------------
-- 2. Orphan check: child rows without a parent (every value must be 0)
---------------------------------------------------------------
SELECT 'mines -> mine_types' AS relationship, COUNT(*) AS orphans
FROM mines m WHERE NOT EXISTS (SELECT 1 FROM mine_types t WHERE t.mine_type = m.mine_type)
UNION ALL
SELECT 'equipment -> mines', COUNT(*)
FROM equipment e WHERE NOT EXISTS (SELECT 1 FROM mines m WHERE m.mine_id = e.mine_id)
UNION ALL
SELECT 'equipment_inspections -> equipment', COUNT(*)
FROM equipment_inspections i WHERE NOT EXISTS (SELECT 1 FROM equipment e WHERE e.equipment_id = i.equipment_id)
UNION ALL
SELECT 'safety_incidents -> mines', COUNT(*)
FROM safety_incidents s WHERE NOT EXISTS (SELECT 1 FROM mines m WHERE m.mine_id = s.mine_id)
UNION ALL
SELECT 'safety_incidents -> equipment (when set)', COUNT(*)
FROM safety_incidents s
WHERE s.equipment_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM equipment e WHERE e.equipment_id = s.equipment_id)
UNION ALL
SELECT 'grafana_alert_logs -> equipment', COUNT(*)
FROM grafana_alert_logs g WHERE NOT EXISTS (SELECT 1 FROM equipment e WHERE e.equipment_id = g.equipment_id);

---------------------------------------------------------------
-- 3. All constraints still ENABLED and VALIDATED
---------------------------------------------------------------
SELECT status, validated, COUNT(*) AS constraints_count
FROM user_constraints
WHERE table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS',
                     'SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
GROUP BY status, validated;

-- Must return no rows
SELECT constraint_name, table_name, status, validated
FROM user_constraints
WHERE table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS',
                     'SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
  AND (status <> 'ENABLED' OR validated <> 'VALIDATED');

---------------------------------------------------------------
-- 4. Join, GROUP BY and subquery tests
---------------------------------------------------------------
-- Join (3 tables): machines per mine and mine type
SELECT m.mine_name, t.mine_type, COUNT(e.equipment_id) AS machines
FROM mines m
JOIN mine_types t ON t.mine_type = m.mine_type
LEFT JOIN equipment e ON e.mine_id = m.mine_id
GROUP BY m.mine_name, t.mine_type
ORDER BY m.mine_name;

-- GROUP BY: inspections and average process temperature per equipment type
SELECT e.equipment_type,
       COUNT(*) AS inspections,
       ROUND(AVG(i.telemetry_temperature_c), 1) AS avg_temperature_c,
       SUM(CASE WHEN i.result_status = 'CRITICAL_FAIL' THEN 1 ELSE 0 END) AS critical_fails
FROM equipment_inspections i
JOIN equipment e ON e.equipment_id = i.equipment_id
GROUP BY e.equipment_type
ORDER BY critical_fails DESC;

-- Subquery: machines whose risk score is above the average
SELECT equipment_code, equipment_name, risk_score
FROM equipment
WHERE risk_score > (SELECT AVG(risk_score) FROM equipment)
ORDER BY risk_score DESC
FETCH FIRST 10 ROWS ONLY;
