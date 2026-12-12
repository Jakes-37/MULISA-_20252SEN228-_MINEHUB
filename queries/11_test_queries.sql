-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: test_queries.sql (repo folder: queries/)
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: test queries (joins, GROUP BY, subqueries, views).

SET LINESIZE 200
SET PAGESIZE 100

---------------------------------------------------------------
-- JOINS
---------------------------------------------------------------
-- J1. Machine, its mine and the mine type risk factor (3 tables)
SELECT e.equipment_code, e.equipment_type, m.mine_name, t.mine_type, t.env_severity_factor
FROM equipment e
JOIN mines m      ON m.mine_id = e.mine_id
JOIN mine_types t ON t.mine_type = m.mine_type
ORDER BY e.equipment_code
FETCH FIRST 15 ROWS ONLY;

-- J2. Latest critical failures with the machine and the mine
SELECT i.inspection_date, e.equipment_code, m.mine_name, i.defect_notes, i.telemetry_temperature_c
FROM equipment_inspections i
JOIN equipment e ON e.equipment_id = i.equipment_id
JOIN mines m     ON m.mine_id = e.mine_id
WHERE i.result_status = 'CRITICAL_FAIL'
ORDER BY i.inspection_date DESC
FETCH FIRST 15 ROWS ONLY;

-- J3. LEFT JOIN: incidents with the machine name (NULL when no machine is linked)
SELECT s.incident_id, s.incident_date, s.severity_level, s.incident_category,
       NVL(e.equipment_code, 'NO MACHINE') AS equipment_code
FROM safety_incidents s
LEFT JOIN equipment e ON e.equipment_id = s.equipment_id
ORDER BY s.incident_date DESC
FETCH FIRST 15 ROWS ONLY;

---------------------------------------------------------------
-- GROUP BY
---------------------------------------------------------------
-- G1. Incidents and injuries per mine
SELECT m.mine_name, COUNT(*) AS incidents, SUM(s.injuries_count) AS total_injuries
FROM safety_incidents s
JOIN mines m ON m.mine_id = s.mine_id
GROUP BY m.mine_name
ORDER BY incidents DESC;

-- G2. Incidents per severity (HAVING filters groups)
SELECT severity_level, COUNT(*) AS incidents
FROM safety_incidents
GROUP BY severity_level
HAVING COUNT(*) >= 1
ORDER BY incidents DESC;

-- G3. Inspection results per equipment type
SELECT e.equipment_type, i.result_status, COUNT(*) AS inspections
FROM equipment_inspections i
JOIN equipment e ON e.equipment_id = i.equipment_id
GROUP BY e.equipment_type, i.result_status
ORDER BY e.equipment_type, i.result_status;

-- G4. Alerts per level and status
SELECT alert_level, alert_status, COUNT(*) AS alerts, MAX(days_overdue) AS max_days_overdue
FROM grafana_alert_logs
GROUP BY alert_level, alert_status
ORDER BY alert_level, alert_status;

---------------------------------------------------------------
-- SUBQUERIES
---------------------------------------------------------------
-- S1. Machines with a risk score above the average
SELECT equipment_code, risk_score
FROM equipment
WHERE risk_score > (SELECT AVG(risk_score) FROM equipment)
ORDER BY risk_score DESC
FETCH FIRST 10 ROWS ONLY;

-- S2. Mines with more incidents than the average mine
SELECT m.mine_name, COUNT(*) AS incidents
FROM safety_incidents s
JOIN mines m ON m.mine_id = s.mine_id
GROUP BY m.mine_name
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM safety_incidents GROUP BY mine_id))
ORDER BY incidents DESC;

-- S3. NOT EXISTS: machines that never had an incident
SELECT e.equipment_code, e.equipment_type
FROM equipment e
WHERE NOT EXISTS (SELECT 1 FROM safety_incidents s WHERE s.equipment_id = e.equipment_id)
ORDER BY e.equipment_code
FETCH FIRST 15 ROWS ONLY;

-- S4. Correlated subquery: most recent inspection of each machine
SELECT e.equipment_code, i.inspection_date, i.result_status
FROM equipment e
JOIN equipment_inspections i ON i.equipment_id = e.equipment_id
WHERE i.inspection_date = (SELECT MAX(i2.inspection_date)
                             FROM equipment_inspections i2
                            WHERE i2.equipment_id = e.equipment_id)
ORDER BY e.equipment_code
FETCH FIRST 15 ROWS ONLY;

---------------------------------------------------------------
-- VIEWS (list the views, then query each one)
---------------------------------------------------------------
SELECT view_name FROM user_views ORDER BY view_name;

SELECT * FROM vw_equipment_overview ORDER BY equipment_code FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_incident_summary_by_mine ORDER BY incidents DESC;
SELECT * FROM vw_inspection_summary_by_type ORDER BY critical_fails DESC;
SELECT * FROM vw_grafana_overdue_alerts ORDER BY days_overdue DESC FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_active_mines ORDER BY mine_code;
