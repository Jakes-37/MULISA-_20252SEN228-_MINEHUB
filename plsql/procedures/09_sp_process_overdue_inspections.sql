-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 09_sp_process_overdue_inspections.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: daily batch step. (1) OPERATIONAL machines whose next inspection date has passed become
-- INSPECTION_OVERDUE. (2) An ACTIVE alert is created for each overdue machine that has no ACTIVE alert yet
-- (WARNING 1 to 14 days overdue, CRITICAL above 14). Both steps are set-based (one statement each).
-- Parameters: OUT number of machines flagged, OUT number of alerts created.
-- Transaction: SAVEPOINT, no COMMIT (pkg_minehub.run_daily_job commits).
-- Errors: -20401 unexpected error (both steps are undone).

CREATE OR REPLACE PROCEDURE sp_process_overdue_inspections (
  p_equipment_flagged OUT PLS_INTEGER,
  p_alerts_created    OUT PLS_INTEGER) IS
BEGIN
  p_equipment_flagged := 0;
  p_alerts_created    := 0;
  SAVEPOINT sp_overdue_start;

  UPDATE equipment
     SET current_status = pkg_minehub.c_status_overdue
   WHERE next_inspection_due < TRUNC(SYSDATE)
     AND current_status = pkg_minehub.c_status_operational;
  p_equipment_flagged := SQL%ROWCOUNT;

  INSERT INTO grafana_alert_logs (equipment_id, alert_level, days_overdue, alert_status)
  SELECT o.equipment_id,
         CASE WHEN o.days_late > pkg_minehub.c_critical_days
              THEN pkg_minehub.c_alert_critical ELSE pkg_minehub.c_alert_warning END,
         o.days_late,
         pkg_minehub.c_alert_active
    FROM (SELECT equipment_id,
                 TRUNC(SYSDATE) - TRUNC(next_inspection_due) AS days_late
            FROM equipment
           WHERE next_inspection_due < TRUNC(SYSDATE)
             AND current_status <> pkg_minehub.c_status_out) o
   WHERE NOT EXISTS (SELECT 1
                       FROM grafana_alert_logs a
                      WHERE a.equipment_id = o.equipment_id
                        AND a.alert_status = pkg_minehub.c_alert_active);
  p_alerts_created := SQL%ROWCOUNT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO SAVEPOINT sp_overdue_start;
    p_equipment_flagged := 0;
    p_alerts_created    := 0;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20401, 'sp_process_overdue_inspections failed: ' || SQLERRM);
END sp_process_overdue_inspections;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'SP_PROCESS_OVERDUE_INSPECTIONS';
SELECT name, line, text FROM user_errors WHERE name = 'SP_PROCESS_OVERDUE_INSPECTIONS';
