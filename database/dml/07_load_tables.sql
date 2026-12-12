-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 07_load_tables.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: move cleaned data from stg_equipment_clean into the final tables,
--          parent tables first, then child tables.
--
-- Data sources:
--   EQUIPMENT_INSPECTIONS : 10,000 real CSV rows (one per UDI, source_udi = UDI)
--   EQUIPMENT             : 200 machines built by grouping the CSV rows, 50 per machine
--   MINES, SAFETY_INCIDENTS, GRAFANA_ALERT_LOGS : SYNTHETIC (the CSV has no such data)
--   Inspection dates and inspector codes are generated (the CSV has none).
--   telemetry_temperature_c = process temperature in Kelvin - 273.15
--
-- Run this script ONCE. To run it again, run the reset block at the bottom first.
-- MINE_TYPES already has 3 rows from 01_create_tables.sql, so it is not loaded here.

---------------------------------------------------------------
-- 1. MINES (parent, synthetic, 8 rows)
---------------------------------------------------------------
INSERT INTO mines (mine_code, mine_name, location, mine_type, status)
SELECT 'MN-001', 'Rulindo Demo Mine',   'Rulindo',   'UNDERGROUND', 'ACTIVE'    FROM dual UNION ALL
SELECT 'MN-002', 'Rubavu Demo Mine',    'Rubavu',    'OPEN_PIT',    'ACTIVE'    FROM dual UNION ALL
SELECT 'MN-003', 'Kayonza Demo Mine',   'Kayonza',   'OPEN_PIT',    'ACTIVE'    FROM dual UNION ALL
SELECT 'MN-004', 'Ngororero Demo Mine', 'Ngororero', 'UNDERGROUND', 'ACTIVE'    FROM dual UNION ALL
SELECT 'MN-005', 'Gakenke Demo Mine',   'Gakenke',   'UNDERGROUND', 'SUSPENDED' FROM dual UNION ALL
SELECT 'MN-006', 'Rusizi Demo Quarry',  'Rusizi',    'SURFACE',     'ACTIVE'    FROM dual UNION ALL
SELECT 'MN-007', 'Rwamagana Demo Quarry','Rwamagana','SURFACE',     'ACTIVE'    FROM dual UNION ALL
SELECT 'MN-008', 'Nyamagabe Demo Mine', 'Nyamagabe', 'OPEN_PIT',    'ACTIVE'    FROM dual;
COMMIT;

---------------------------------------------------------------
-- 2. EQUIPMENT (child of MINES): 200 machines, EQ-001 to EQ-200
--    last_inspection_date and next_inspection_due are set in step 4,
--    after the inspections exist. next_inspection_due gets a placeholder now.
---------------------------------------------------------------
INSERT INTO equipment
  (equipment_code, mine_id, equipment_name, equipment_type, model_number,
   purchase_date, baseline_interval_days, risk_score, current_status,
   last_inspection_date, next_inspection_due)
WITH numbered AS (
  SELECT c.*, CEIL(ROW_NUMBER() OVER (ORDER BY c.udi) / 50) AS n
  FROM stg_equipment_clean c
),
agg AS (
  SELECT n, SUM(target) AS failures, AVG(tool_wear_min) AS avg_wear
  FROM numbered
  GROUP BY n
),
ranked_mines AS (
  SELECT mine_id, ROW_NUMBER() OVER (ORDER BY mine_code) AS mrn
  FROM mines
),
typed AS (
  SELECT a.*,
         CASE MOD(a.n - 1, 6)
           WHEN 0 THEN 'HAUL_TRUCK'
           WHEN 1 THEN 'EXCAVATOR'
           WHEN 2 THEN 'VENTILATION_FAN'
           WHEN 3 THEN 'CRUSHER'
           WHEN 4 THEN 'DRILL_RIG'
           ELSE 'CONVEYOR_BELT'
         END AS etype
  FROM agg a
)
SELECT 'EQ-' || LPAD(t.n, 3, '0'),
       m.mine_id,
       INITCAP(REPLACE(t.etype, '_', ' ')) || ' ' || LPAD(t.n, 3, '0'),
       t.etype,
       'MDL-' || (1000 + t.n),
       DATE '2018-01-01' + MOD(t.n * 97, 2000),
       CASE MOD(t.n, 3) WHEN 0 THEN 7 WHEN 1 THEN 15 ELSE 30 END,
       LEAST(100, GREATEST(1, ROUND(10 + t.failures * 20 + t.avg_wear / 10))),
       'OPERATIONAL',
       NULL,
       DATE '2027-12-31'
FROM typed t
JOIN ranked_mines m ON m.mrn = MOD(t.n - 1, 8) + 1
ORDER BY t.n;
COMMIT;

---------------------------------------------------------------
-- 3. EQUIPMENT_INSPECTIONS (child of EQUIPMENT): all 10,000 CSV rows
--    50 rows per machine, 5 days apart, so (equipment, date) never repeats.
---------------------------------------------------------------
INSERT INTO equipment_inspections
  (equipment_id, inspection_date, inspector_code, result_status, defect_notes,
   telemetry_temperature_c, rotational_speed_rpm, torque_nm, tool_wear_min, source_udi)
SELECT e.equipment_id,
       DATE '2026-01-05' + MOD(x.n * 7, 70) + MOD(x.rn - 1, 50) * 5,
       'INS-' || LPAD(MOD(x.udi, 12) + 1, 3, '0'),
       CASE WHEN x.target = 1 THEN 'CRITICAL_FAIL'
            WHEN x.failure_type <> 'No Failure' THEN 'MINOR_DEFECT'
            ELSE 'PASSED' END,
       CASE WHEN x.failure_type = 'No Failure'
            THEN CASE WHEN x.target = 1
                      THEN 'Failure flagged, type not recorded in source data' END
            ELSE x.failure_type END,
       ROUND(x.process_temp_k - 273.15, 1),
       x.rotational_speed_rpm,
       x.torque_nm,
       x.tool_wear_min,
       x.udi
FROM (
  SELECT c.*,
         ROW_NUMBER() OVER (ORDER BY c.udi) AS rn,
         CEIL(ROW_NUMBER() OVER (ORDER BY c.udi) / 50) AS n
  FROM stg_equipment_clean c
) x
JOIN equipment e ON e.equipment_code = 'EQ-' || LPAD(x.n, 3, '0');
COMMIT;

---------------------------------------------------------------
-- 4. Update EQUIPMENT from its real inspections
---------------------------------------------------------------
UPDATE equipment e
   SET last_inspection_date =
         (SELECT MAX(i.inspection_date)
            FROM equipment_inspections i
           WHERE i.equipment_id = e.equipment_id);

UPDATE equipment
   SET next_inspection_due = last_inspection_date + baseline_interval_days;

UPDATE equipment
   SET current_status =
         CASE WHEN MOD(equipment_id, 25) = 0 THEN 'UNDER_REPAIR'
              WHEN MOD(equipment_id, 40) = 0 THEN 'OUT_OF_SERVICE'
              WHEN next_inspection_due < TRUNC(SYSDATE) THEN 'INSPECTION_OVERDUE'
              ELSE 'OPERATIONAL' END;
COMMIT;

---------------------------------------------------------------
-- 5. SAFETY_INCIDENTS (child of MINES and EQUIPMENT): 150 synthetic rows
--    Every 4th incident has no equipment (equipment_id NULL).
---------------------------------------------------------------
INSERT INTO safety_incidents
  (mine_id, equipment_id, incident_date, severity_level, incident_category,
   injuries_count, description, data_source)
WITH ranked_mines AS (
  SELECT mine_id, mine_name, ROW_NUMBER() OVER (ORDER BY mine_code) AS mrn
  FROM mines
),
ranked_equipment AS (
  SELECT equipment_id, mine_id,
         ROW_NUMBER() OVER (PARTITION BY mine_id ORDER BY equipment_id) AS erank
  FROM equipment
),
gen AS (
  SELECT LEVEL AS i,
         MOD(LEVEL - 1, 8) + 1                         AS mrn,
         MOD(TRUNC((LEVEL - 1) / 8), 25) + 1           AS erank,
         CASE MOD(LEVEL * 7, 10)
           WHEN 8 THEN 'HIGH' WHEN 9 THEN 'CRITICAL'
           WHEN 5 THEN 'MEDIUM' WHEN 6 THEN 'MEDIUM' WHEN 7 THEN 'MEDIUM'
           ELSE 'LOW' END                              AS sev,
         CASE MOD(LEVEL, 5)
           WHEN 0 THEN 'MECHANICAL_FAILURE'
           WHEN 1 THEN 'ELECTRICAL_HAZARD'
           WHEN 2 THEN 'STRUCTURAL_DEFECT'
           WHEN 3 THEN 'OPERATOR_ERROR'
           ELSE 'OVERHEATING' END                      AS cat
  FROM dual
  CONNECT BY LEVEL <= 150
)
SELECT m.mine_id,
       CASE WHEN MOD(g.i, 4) = 0 THEN NULL ELSE re.equipment_id END,
       TRUNC(SYSDATE) - 1 - MOD(g.i * 17, 360),
       g.sev,
       g.cat,
       CASE g.sev WHEN 'LOW' THEN 0
                  WHEN 'MEDIUM' THEN MOD(g.i, 2)
                  WHEN 'HIGH' THEN 1 + MOD(g.i, 3)
                  ELSE 2 + MOD(g.i, 4) END,
       'Synthetic incident: ' || REPLACE(LOWER(g.cat), '_', ' ') || ' at ' || m.mine_name,
       'SYNTHETIC'
FROM gen g
JOIN ranked_mines m      ON m.mrn = g.mrn
JOIN ranked_equipment re ON re.mine_id = m.mine_id AND re.erank = g.erank;
COMMIT;

---------------------------------------------------------------
-- 6. GRAFANA_ALERT_LOGS (child of EQUIPMENT): one alert per overdue machine
--    WARNING = 1 to 14 days overdue, CRITICAL = more than 14 (ck_alerts_level_days)
---------------------------------------------------------------
INSERT INTO grafana_alert_logs (equipment_id, alert_level, days_overdue, alert_status)
SELECT equipment_id,
       CASE WHEN d <= 14 THEN 'WARNING' ELSE 'CRITICAL' END,
       d,
       CASE MOD(ROW_NUMBER() OVER (ORDER BY equipment_id), 3)
         WHEN 0 THEN 'RESOLVED' WHEN 1 THEN 'ACTIVE' ELSE 'ACKNOWLEDGED' END
FROM (
  SELECT equipment_id, TRUNC(SYSDATE) - next_inspection_due AS d
  FROM equipment
  WHERE current_status = 'INSPECTION_OVERDUE'
)
WHERE d >= 1;
COMMIT;

---------------------------------------------------------------
-- 7. Quick results (take your screenshot of these)
---------------------------------------------------------------
SELECT 'MINE_TYPES' AS table_name, COUNT(*) AS rows_count FROM mine_types UNION ALL
SELECT 'MINES',                    COUNT(*) FROM mines UNION ALL
SELECT 'EQUIPMENT',                COUNT(*) FROM equipment UNION ALL
SELECT 'EQUIPMENT_INSPECTIONS',    COUNT(*) FROM equipment_inspections UNION ALL
SELECT 'SAFETY_INCIDENTS',         COUNT(*) FROM safety_incidents UNION ALL
SELECT 'GRAFANA_ALERT_LOGS',       COUNT(*) FROM grafana_alert_logs;

SELECT current_status, COUNT(*) AS machines FROM equipment GROUP BY current_status ORDER BY current_status;

SELECT result_status, COUNT(*) AS inspections FROM equipment_inspections GROUP BY result_status ORDER BY result_status;

SELECT alert_level, COUNT(*) AS alerts FROM grafana_alert_logs GROUP BY alert_level ORDER BY alert_level;
