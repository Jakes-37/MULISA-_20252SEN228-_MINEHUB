-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 04_views.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Run AFTER the data is loaded, so the views return rows.

SET LINESIZE 200
SET PAGESIZE 100

---------------------------------------------------------------
-- 1. Reporting view: every machine with its mine and mine type (3 tables joined)
---------------------------------------------------------------
CREATE OR REPLACE VIEW vw_equipment_overview AS
SELECT e.equipment_code, e.equipment_name, e.equipment_type,
       m.mine_name, m.location, t.mine_type, t.env_severity_factor,
       e.risk_score, e.current_status, e.next_inspection_due
FROM equipment e
JOIN mines m      ON m.mine_id = e.mine_id
JOIN mine_types t ON t.mine_type = m.mine_type;

SELECT * FROM vw_equipment_overview ORDER BY equipment_code FETCH FIRST 10 ROWS ONLY;

---------------------------------------------------------------
-- 2. Summary view (GROUP BY): incidents and injuries per mine
---------------------------------------------------------------
CREATE OR REPLACE VIEW vw_incident_summary_by_mine AS
SELECT m.mine_name, m.mine_type,
       COUNT(*) AS incidents,
       SUM(s.injuries_count) AS total_injuries,
       SUM(CASE WHEN s.severity_level IN ('HIGH','CRITICAL') THEN 1 ELSE 0 END) AS serious_incidents
FROM safety_incidents s
JOIN mines m ON m.mine_id = s.mine_id
GROUP BY m.mine_name, m.mine_type;

SELECT * FROM vw_incident_summary_by_mine ORDER BY incidents DESC;

---------------------------------------------------------------
-- 3. Summary view (GROUP BY): inspection results per equipment type
---------------------------------------------------------------
CREATE OR REPLACE VIEW vw_inspection_summary_by_type AS
SELECT e.equipment_type,
       COUNT(*) AS inspections,
       ROUND(AVG(i.telemetry_temperature_c), 1) AS avg_temperature_c,
       ROUND(AVG(i.tool_wear_min), 1) AS avg_tool_wear_min,
       SUM(CASE WHEN i.result_status = 'CRITICAL_FAIL' THEN 1 ELSE 0 END) AS critical_fails
FROM equipment_inspections i
JOIN equipment e ON e.equipment_id = i.equipment_id
GROUP BY e.equipment_type;

SELECT * FROM vw_inspection_summary_by_type ORDER BY critical_fails DESC;

---------------------------------------------------------------
-- 4. Protected view WITH READ ONLY: feed for the Grafana overdue dashboard.
--    The dashboard only reads, so no insert, update or delete may go through it.
---------------------------------------------------------------
CREATE OR REPLACE VIEW vw_grafana_overdue_alerts AS
SELECT g.alert_id, e.equipment_code, m.mine_name,
       g.alert_level, g.days_overdue, g.alert_status, g.alert_timestamp
FROM grafana_alert_logs g
JOIN equipment e ON e.equipment_id = g.equipment_id
JOIN mines m     ON m.mine_id = e.mine_id
WHERE g.alert_status <> 'RESOLVED'
WITH READ ONLY;

SELECT * FROM vw_grafana_overdue_alerts ORDER BY days_overdue DESC FETCH FIRST 10 ROWS ONLY;

-- EXPECTED ERROR: ORA-42399 cannot perform a DML operation on a read-only view
DELETE FROM vw_grafana_overdue_alerts WHERE alert_id = 1;

---------------------------------------------------------------
-- 5. Protected view WITH CHECK OPTION: only ACTIVE mines can be edited through it,
--    and a change may not make a row disappear from the view.
---------------------------------------------------------------
CREATE OR REPLACE VIEW vw_active_mines AS
SELECT mine_id, mine_code, mine_name, location, mine_type, status
FROM mines
WHERE status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_mines;

SELECT * FROM vw_active_mines ORDER BY mine_code;

-- EXPECTED ERROR: ORA-01402 view WITH CHECK OPTION where-clause violation
UPDATE vw_active_mines SET status = 'CLOSED' WHERE mine_code = 'MN-001';

ROLLBACK;
