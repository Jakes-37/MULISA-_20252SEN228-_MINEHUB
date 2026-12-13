-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 08_sp_register_incident.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: records a safety incident. If a machine is involved, its risk score and interval are recalculated;
-- for a HIGH or CRITICAL incident an OPERATIONAL machine is forced into re-inspection
-- (next inspection due today, status INSPECTION_OVERDUE). Incident and machine update succeed or fail together.
-- Parameters: IN mine, optional machine, severity, category, injuries (default 0), description; OUT new incident id.
-- Transaction: SAVEPOINT, no COMMIT (the caller decides).
-- Errors: -20301 mine not found, -20302 machine does not belong to that mine, -20303 machine not found,
--         -20304 a value is not allowed (CHECK constraint), -20309 unexpected error.

CREATE OR REPLACE PROCEDURE sp_register_incident (
  p_mine_id           IN  mines.mine_id%TYPE,
  p_equipment_id      IN  equipment.equipment_id%TYPE DEFAULT NULL,
  p_severity_level    IN  safety_incidents.severity_level%TYPE,
  p_incident_category IN  safety_incidents.incident_category%TYPE,
  p_injuries_count    IN  safety_incidents.injuries_count%TYPE DEFAULT 0,
  p_description       IN  safety_incidents.description%TYPE,
  p_incident_id       OUT safety_incidents.incident_id%TYPE) IS
  e_mine_mismatch   EXCEPTION;
  e_parent_missing  EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_parent_missing, -2291);
  e_check_violated  EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
  v_eq_mine    equipment.mine_id%TYPE;
  v_status     equipment.current_status%TYPE;
  v_due        equipment.next_inspection_due%TYPE;
  v_score      equipment.risk_score%TYPE;
  v_interval   equipment.baseline_interval_days%TYPE;
  v_new_status equipment.current_status%TYPE;
  v_new_due    equipment.next_inspection_due%TYPE;
BEGIN
  p_incident_id := NULL;
  SAVEPOINT sp_register_incident_start;

  IF p_equipment_id IS NOT NULL THEN
    SELECT mine_id INTO v_eq_mine FROM equipment WHERE equipment_id = p_equipment_id;
    IF v_eq_mine <> p_mine_id THEN
      RAISE e_mine_mismatch;
    END IF;
  END IF;

  INSERT INTO safety_incidents (mine_id, equipment_id, incident_date, severity_level,
                                incident_category, injuries_count, description)
  VALUES (p_mine_id, p_equipment_id, SYSDATE, p_severity_level,
          p_incident_category, p_injuries_count, p_description)
  RETURNING incident_id INTO p_incident_id;

  IF p_equipment_id IS NOT NULL THEN
    SELECT current_status, next_inspection_due INTO v_status, v_due
      FROM equipment WHERE equipment_id = p_equipment_id FOR UPDATE;

    v_score      := fn_calculate_rbi_score(p_equipment_id);
    v_interval   := fn_interval_for_score(v_score);
    v_new_status := v_status;
    v_new_due    := v_due;
    IF p_severity_level IN (pkg_minehub.c_sev_high, pkg_minehub.c_sev_critical)
       AND v_status = pkg_minehub.c_status_operational THEN
      v_new_status := pkg_minehub.c_status_overdue;
      v_new_due    := LEAST(v_due, TRUNC(SYSDATE));
    END IF;

    UPDATE equipment
       SET risk_score             = v_score,
           baseline_interval_days = v_interval,
           current_status         = v_new_status,
           next_inspection_due    = v_new_due
     WHERE equipment_id = p_equipment_id;
  END IF;
EXCEPTION
  WHEN e_mine_mismatch THEN
    ROLLBACK TO SAVEPOINT sp_register_incident_start;
    p_incident_id := NULL;
    RAISE_APPLICATION_ERROR(-20302, 'sp_register_incident: equipment ' || p_equipment_id ||
      ' does not belong to mine ' || p_mine_id || '.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO SAVEPOINT sp_register_incident_start;
    p_incident_id := NULL;
    RAISE_APPLICATION_ERROR(-20303, 'sp_register_incident: equipment ' || p_equipment_id || ' was not found.');
  WHEN e_parent_missing THEN
    ROLLBACK TO SAVEPOINT sp_register_incident_start;
    p_incident_id := NULL;
    RAISE_APPLICATION_ERROR(-20301, 'sp_register_incident: mine ' || p_mine_id || ' was not found.');
  WHEN e_check_violated THEN
    ROLLBACK TO SAVEPOINT sp_register_incident_start;
    p_incident_id := NULL;
    RAISE_APPLICATION_ERROR(-20304, 'sp_register_incident: a value is not allowed. Severity must be LOW, MEDIUM, HIGH or ' ||
      'CRITICAL, the category must be a listed category, and injuries cannot be negative.');
  WHEN OTHERS THEN
    ROLLBACK TO SAVEPOINT sp_register_incident_start;
    p_incident_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20309, 'sp_register_incident failed: ' || SQLERRM);
END sp_register_incident;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'SP_REGISTER_INCIDENT';
SELECT name, line, text FROM user_errors WHERE name = 'SP_REGISTER_INCIDENT';
