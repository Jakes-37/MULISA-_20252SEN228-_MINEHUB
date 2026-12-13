-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 12_window_functions.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: five window-function analyses. Each has the business question and the decision it supports.

---------------------------------------------------------------
-- A1. RANK within a group
-- Question: which 3 machines at each mine have the highest risk? (ties: the most overdue first)
-- Decision: which machines the inspectors of each mine should visit first.
---------------------------------------------------------------
SELECT mine_code, equipment_code, equipment_name, risk_score, next_inspection_due, mine_rank
FROM (
  SELECT m.mine_code, e.equipment_code, e.equipment_name, e.risk_score, e.next_inspection_due,
         RANK() OVER (PARTITION BY e.mine_id ORDER BY e.risk_score DESC, e.next_inspection_due ASC) AS mine_rank
    FROM equipment e
    JOIN mines m ON m.mine_id = e.mine_id
)
WHERE mine_rank <= 3
ORDER BY mine_code, mine_rank, equipment_code;

---------------------------------------------------------------
-- A2. LAG: compare with the previous row
-- Question: which machines show the biggest temperature rise compared with their previous inspection?
-- Decision: schedule an early check for machines that are heating up.
---------------------------------------------------------------
SELECT equipment_code, inspection_date, telemetry_temperature_c AS temp_c, previous_temp_c, temp_change_c
FROM (
  SELECT e.equipment_code, i.inspection_date, i.telemetry_temperature_c,
         LAG(i.telemetry_temperature_c) OVER (PARTITION BY i.equipment_id ORDER BY i.inspection_date) AS previous_temp_c,
         i.telemetry_temperature_c
           - LAG(i.telemetry_temperature_c) OVER (PARTITION BY i.equipment_id ORDER BY i.inspection_date) AS temp_change_c
    FROM equipment_inspections i
    JOIN equipment e ON e.equipment_id = i.equipment_id
)
WHERE temp_change_c IS NOT NULL
ORDER BY temp_change_c DESC, equipment_code
FETCH FIRST 10 ROWS ONLY;

---------------------------------------------------------------
-- A3. Running total
-- Question: how do injuries add up over time at each mine?
-- Decision: order a safety review at a mine when its cumulative injuries pass an agreed limit.
---------------------------------------------------------------
SELECT m.mine_code, s.incident_date, s.severity_level, s.injuries_count,
       SUM(s.injuries_count) OVER (PARTITION BY s.mine_id
                                   ORDER BY s.incident_date, s.incident_id
                                   ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_injuries
  FROM safety_incidents s
  JOIN mines m ON m.mine_id = s.mine_id
 ORDER BY m.mine_code, s.incident_date, s.incident_id
FETCH FIRST 30 ROWS ONLY;

---------------------------------------------------------------
-- A4. LAG on dates: gap between inspections
-- Question: is each machine inspected as often as its baseline interval requires?
-- Decision: find machines whose real average gap is longer than the baseline and add inspector capacity.
---------------------------------------------------------------
SELECT equipment_code, baseline_interval_days,
       COUNT(gap_days)             AS gaps_counted,
       ROUND(AVG(gap_days), 1)     AS avg_gap_days,
       CASE WHEN AVG(gap_days) > baseline_interval_days THEN 'TOO SLOW' ELSE 'ON SCHEDULE' END AS schedule_status
FROM (
  SELECT e.equipment_code, e.baseline_interval_days,
         i.inspection_date - LAG(i.inspection_date) OVER (PARTITION BY i.equipment_id ORDER BY i.inspection_date) AS gap_days
    FROM equipment_inspections i
    JOIN equipment e ON e.equipment_id = i.equipment_id
)
GROUP BY equipment_code, baseline_interval_days
HAVING COUNT(gap_days) > 0
ORDER BY avg_gap_days DESC, equipment_code
FETCH FIRST 15 ROWS ONLY;

---------------------------------------------------------------
-- A5. NTILE: split the fleet into four groups
-- Question: how is the fleet spread over four risk groups (quartile 1 = highest risk)?
-- Decision: plan the maintenance budget and inspector hours per risk group.
---------------------------------------------------------------
SELECT risk_quartile, COUNT(*) AS machines, MIN(risk_score) AS lowest_score, MAX(risk_score) AS highest_score
FROM (
  SELECT equipment_id, risk_score,
         NTILE(4) OVER (ORDER BY risk_score DESC, equipment_id) AS risk_quartile
    FROM equipment
)
GROUP BY risk_quartile
ORDER BY risk_quartile;
