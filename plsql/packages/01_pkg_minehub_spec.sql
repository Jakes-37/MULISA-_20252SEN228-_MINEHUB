-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 01_pkg_minehub_spec.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: package specification. Public constants (every business rule value lives here, not in the code)
-- and the public subprograms. Run FIRST: the functions and procedures use these constants.
-- Run order for Phase V: 01 spec, 02-05 functions, 06-09 procedures, 10 package body, 11 grants.

CREATE OR REPLACE PACKAGE pkg_minehub AS
  -- Status, result, severity and alert values (must match the CHECK constraints)
  c_status_operational CONSTANT equipment.current_status%TYPE := 'OPERATIONAL';
  c_status_overdue     CONSTANT equipment.current_status%TYPE := 'INSPECTION_OVERDUE';
  c_status_repair      CONSTANT equipment.current_status%TYPE := 'UNDER_REPAIR';
  c_status_out         CONSTANT equipment.current_status%TYPE := 'OUT_OF_SERVICE';
  c_result_critical    CONSTANT equipment_inspections.result_status%TYPE := 'CRITICAL_FAIL';
  c_result_minor       CONSTANT equipment_inspections.result_status%TYPE := 'MINOR_DEFECT';
  c_sev_high           CONSTANT safety_incidents.severity_level%TYPE := 'HIGH';
  c_sev_critical       CONSTANT safety_incidents.severity_level%TYPE := 'CRITICAL';
  c_alert_warning      CONSTANT grafana_alert_logs.alert_level%TYPE := 'WARNING';
  c_alert_critical     CONSTANT grafana_alert_logs.alert_level%TYPE := 'CRITICAL';
  c_alert_active       CONSTANT grafana_alert_logs.alert_status%TYPE := 'ACTIVE';

  -- Risk-based inspection (RBI) rules
  c_score_min           CONSTANT PLS_INTEGER := 1;
  c_score_max           CONSTANT PLS_INTEGER := 100;
  c_high_risk_min       CONSTANT PLS_INTEGER := 70;   -- score >= 70: inspect every 7 days
  c_medium_risk_min     CONSTANT PLS_INTEGER := 40;   -- score 40 to 69: every 15 days
  c_interval_high       CONSTANT PLS_INTEGER := 7;
  c_interval_medium     CONSTANT PLS_INTEGER := 15;
  c_interval_low        CONSTANT PLS_INTEGER := 30;   -- score below 40: every 30 days
  c_critical_days       CONSTANT PLS_INTEGER := 14;   -- more than 14 days overdue = CRITICAL alert
  c_history_months      CONSTANT PLS_INTEGER := 12;   -- incidents and inspections of the last 12 months count
  c_base_points         CONSTANT PLS_INTEGER := 10;
  c_age_points_per_year CONSTANT PLS_INTEGER := 2;
  c_age_max_points      CONSTANT PLS_INTEGER := 20;
  c_points_per_incident CONSTANT PLS_INTEGER := 5;
  c_incident_max_points CONSTANT PLS_INTEGER := 25;
  c_points_critical     CONSTANT PLS_INTEGER := 8;    -- per CRITICAL_FAIL inspection
  c_points_minor        CONSTANT PLS_INTEGER := 3;    -- per MINOR_DEFECT inspection
  c_defect_max_points   CONSTANT PLS_INTEGER := 35;

  -- Recalculates risk score and baseline interval of every machine in bulk (explicit cursor, BULK COLLECT, FORALL).
  PROCEDURE refresh_all_risk_scores (p_batch_size   IN  PLS_INTEGER DEFAULT 50,
                                     p_rows_updated OUT PLS_INTEGER);

  -- Daily job: flag overdue machines, create alerts, refresh risk scores, then COMMIT.
  PROCEDURE run_daily_job (p_equipment_flagged  OUT PLS_INTEGER,
                           p_alerts_created     OUT PLS_INTEGER,
                           p_risk_rows_updated  OUT PLS_INTEGER);

  -- Number of overdue machines, for one mine or (NULL) for all mines.
  FUNCTION count_overdue (p_mine_id IN mines.mine_id%TYPE DEFAULT NULL) RETURN PLS_INTEGER;
END pkg_minehub;
/

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PKG_MINEHUB';
SELECT name, type, line, text FROM user_errors WHERE name = 'PKG_MINEHUB';
