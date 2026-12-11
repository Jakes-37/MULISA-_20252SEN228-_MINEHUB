-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 04_views.sql


SET LINESIZE 200 PAGESIZE 50


-- 1. REPORTING VIEW: joins 3 tables into one readable inspection report

CREATE OR REPLACE VIEW vw_inspection_report AS
SELECT i.inspection_id,
       i.inspection_date,
       m.mine_code,
       m.mine_name,
       m.location,
       e.equipment_code,
       e.equipment_name,
       e.equipment_type,
       i.inspector_code,
       i.result_status,
       i.telemetry_temperature_c,
       i.torque_nm,
       i.tool_wear_min,
       i.defect_notes
FROM   equipment_inspections i
JOIN   equipment e ON e.equipment_id = i.equipment_id
JOIN   mines     m ON m.mine_id      = e.mine_id;


-- 2. SUMMARY VIEW (GROUP BY): incidents and injuries per mine and severity

CREATE OR REPLACE VIEW vw_incident_summary AS
SELECT m.mine_code,
       m.mine_name,
       s.severity_level,
       COUNT(*)              AS incident_count,
       SUM(s.injuries_count) AS total_injuries
FROM   safety_incidents s
JOIN   mines m ON m.mine_id = s.mine_id
GROUP  BY m.mine_code, m.mine_name, s.severity_level;


-- 3. SUMMARY VIEW (GROUP BY): health of each machine from its inspections

CREATE OR REPLACE VIEW vw_equipment_health AS
SELECT e.equipment_id,
       e.equipment_code,
       e.equipment_type,
       COUNT(i.inspection_id)                                           AS inspections,
       SUM(CASE WHEN i.result_status = 'CRITICAL_FAIL' THEN 1 ELSE 0 END) AS critical_fails,
       ROUND(AVG(i.telemetry_temperature_c), 1)                         AS avg_temperature_c,
       MAX(i.inspection_date)                                           AS last_inspection
FROM   equipment e
LEFT   JOIN equipment_inspections i ON i.equipment_id = e.equipment_id
GROUP  BY e.equipment_id, e.equipment_code, e.equipment_type;


-- 4. PROTECTED VIEW WITH READ ONLY: overdue machines for Grafana.
--    Chosen READ ONLY because a dashboard must only read;
--    change equipment data through the view.

CREATE OR REPLACE VIEW vw_grafana_overdue_alerts AS
SELECT e.equipment_id,
       e.equipment_code,
       e.equipment_type,
       m.mine_name,
       m.location,
       e.risk_score,
       e.next_inspection_due,
       TRUNC(SYSDATE) - TRUNC(e.next_inspection_due) AS days_overdue,
       CASE WHEN TRUNC(SYSDATE) - TRUNC(e.next_inspection_due) > 14 THEN 'CRITICAL'
            ELSE 'WARNING' END                       AS alert_level,
       e.current_status
FROM   equipment e
JOIN   mines m ON m.mine_id = e.mine_id
WHERE  e.next_inspection_due < TRUNC(SYSDATE)
AND    e.current_status <> 'OUT_OF_SERVICE'
WITH READ ONLY;


-- 5. PROTECTED VIEW WITH CHECK OPTION: only ACTIVE mines can be inserted or
--    updated through this view; a row that would leave the view is rejected.

CREATE OR REPLACE VIEW vw_active_mines AS
SELECT mine_id, mine_code, mine_name, location, mine_type, status
FROM   mines
WHERE  status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_mines;


-- Query every view 

SELECT * FROM vw_inspection_report         WHERE ROWNUM <= 10;
SELECT * FROM vw_incident_summary          ORDER BY mine_code, severity_level;
SELECT * FROM vw_equipment_health          WHERE ROWNUM <= 10;
SELECT * FROM vw_grafana_overdue_alerts    WHERE ROWNUM <= 10;
SELECT * FROM vw_active_mines;


--Test to Show the protection working (each statement must fail):
-- UPDATE vw_grafana_overdue_alerts SET risk_score = 99;                 -- ORA-42399
-- UPDATE vw_active_mines SET status = 'CLOSED' WHERE ROWNUM = 1;        -- ORA-01402
