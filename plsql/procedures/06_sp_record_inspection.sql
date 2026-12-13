-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 06_sp_record_inspection.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: records one inspection and updates the machine as ONE unit of work:
--   insert the inspection, recalculate risk score and interval, set last and next inspection dates and status.
-- Parameters: IN machine, inspector, result, optional date (default today) and notes; OUT new inspection id.
-- Transaction: uses a SAVEPOINT and does NOT commit. The caller decides COMMIT or ROLLBACK.
-- Errors: -20101 invalid input (NULL, unknown machine, future date, before purchase, already inspected that day)
--         -20102 machine not found, -20103 value rejected by a CHECK constraint (for example bad result status)
--         -20104 duplicate inspection, -20109 unexpected error. Any error undoes this procedure's own changes.

CREATE OR REPLACE PROCEDURE sp_record_inspection (
  p_equipment_id    IN  equipment.equipment_id%TYPE,
  p_inspector_code  IN  equipment_inspections.inspector_code%TYPE,
  p_result_status   IN  equipment_inspections.result_status%TYPE,
  p_inspection_date IN  DATE DEFAULT NULL,
  p_defect_notes    IN  equipment_inspections.defect_notes%TYPE DEFAULT NULL,
  p_inspection_id   OUT equipment_inspections.inspection_id%TYPE) IS
  e_invalid_input   EXCEPTION;
  e_check_violated  EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
  v_date       DATE;
  v_last       equipment.last_inspection_date%TYPE;
  v_status     equipment.current_status%TYPE;
  v_score      equipment.risk_score%TYPE;
  v_interval   equipment.baseline_interval_days%TYPE;
  v_new_last   DATE;
  v_next       DATE;
  v_new_status equipment.current_status%TYPE;
BEGIN
  p_inspection_id := NULL;
  SAVEPOINT sp_record_inspection_start;

  IF p_inspector_code IS NULL OR p_result_status IS NULL THEN
    RAISE e_invalid_input;
  END IF;
  v_date := TRUNC(NVL(p_inspection_date, SYSDATE));
  IF fn_is_inspection_date_valid(p_equipment_id, v_date) = 'N' THEN
    RAISE e_invalid_input;
  END IF;

  INSERT INTO equipment_inspections (equipment_id, inspection_date, inspector_code, result_status, defect_notes)
  VALUES (p_equipment_id, v_date, p_inspector_code, p_result_status, p_defect_notes)
  RETURNING inspection_id INTO p_inspection_id;

  SELECT last_inspection_date, current_status
    INTO v_last, v_status
    FROM equipment
   WHERE equipment_id = p_equipment_id
     FOR UPDATE;

  v_score      := fn_calculate_rbi_score(p_equipment_id);
  v_interval   := fn_interval_for_score(v_score);
  v_new_last   := GREATEST(NVL(v_last, v_date), v_date);
  v_next       := v_new_last + v_interval;
  v_new_status := CASE
                    WHEN p_result_status = pkg_minehub.c_result_critical THEN pkg_minehub.c_status_repair
                    WHEN v_status        = pkg_minehub.c_status_out      THEN v_status
                    WHEN v_next          < TRUNC(SYSDATE)                THEN pkg_minehub.c_status_overdue
                    ELSE pkg_minehub.c_status_operational
                  END;

  UPDATE equipment
     SET last_inspection_date   = v_new_last,
         next_inspection_due    = v_next,
         risk_score             = v_score,
         baseline_interval_days = v_interval,
         current_status         = v_new_status
   WHERE equipment_id = p_equipment_id;
EXCEPTION
  WHEN e_invalid_input THEN
    ROLLBACK TO SAVEPOINT sp_record_inspection_start;
    p_inspection_id := NULL;
    RAISE_APPLICATION_ERROR(-20101, 'sp_record_inspection: invalid input. Check the machine, the inspector code, ' ||
      'and that the date is not in the future, not before the purchase date and not already inspected.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO SAVEPOINT sp_record_inspection_start;
    p_inspection_id := NULL;
    RAISE_APPLICATION_ERROR(-20102, 'sp_record_inspection: equipment ' || p_equipment_id || ' was not found.');
  WHEN e_check_violated THEN
    ROLLBACK TO SAVEPOINT sp_record_inspection_start;
    p_inspection_id := NULL;
    RAISE_APPLICATION_ERROR(-20103, 'sp_record_inspection: a value is not allowed (for example result status ' ||
      p_result_status || '). Use PASSED, MINOR_DEFECT or CRITICAL_FAIL.');
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO SAVEPOINT sp_record_inspection_start;
    p_inspection_id := NULL;
    RAISE_APPLICATION_ERROR(-20104, 'sp_record_inspection: this machine already has an inspection on that date.');
  WHEN OTHERS THEN
    ROLLBACK TO SAVEPOINT sp_record_inspection_start;
    p_inspection_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20109, 'sp_record_inspection failed: ' || SQLERRM);
END sp_record_inspection;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'SP_RECORD_INSPECTION';
SELECT name, line, text FROM user_errors WHERE name = 'SP_RECORD_INSPECTION';
