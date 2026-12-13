-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 07_sp_set_equipment_status.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: changes the status of a machine. Business rule: a machine whose next inspection date has passed
-- can NOT be set to OPERATIONAL; it stays INSPECTION_OVERDUE.
-- Parameters: IN machine; IN OUT status = the status you ask for on the way in,
--             the status that was really applied on the way out.
-- Transaction: SAVEPOINT, no COMMIT (the caller decides).
-- Errors: -20201 status is NULL, -20202 machine not found, -20203 status not allowed (CHECK constraint),
--         -20209 unexpected error.

CREATE OR REPLACE PROCEDURE sp_set_equipment_status (
  p_equipment_id IN     equipment.equipment_id%TYPE,
  p_status       IN OUT equipment.current_status%TYPE) IS
  e_invalid_input  EXCEPTION;
  e_check_violated EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
  v_due     equipment.next_inspection_due%TYPE;
  v_applied equipment.current_status%TYPE;
BEGIN
  SAVEPOINT sp_set_status_start;

  IF p_status IS NULL THEN
    RAISE e_invalid_input;
  END IF;

  SELECT next_inspection_due INTO v_due
    FROM equipment
   WHERE equipment_id = p_equipment_id
     FOR UPDATE;

  v_applied := p_status;
  IF p_status = pkg_minehub.c_status_operational AND v_due < TRUNC(SYSDATE) THEN
    v_applied := pkg_minehub.c_status_overdue;
  END IF;

  UPDATE equipment SET current_status = v_applied WHERE equipment_id = p_equipment_id;
  p_status := v_applied;
EXCEPTION
  WHEN e_invalid_input THEN
    ROLLBACK TO SAVEPOINT sp_set_status_start;
    RAISE_APPLICATION_ERROR(-20201, 'sp_set_equipment_status: the status cannot be empty.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO SAVEPOINT sp_set_status_start;
    RAISE_APPLICATION_ERROR(-20202, 'sp_set_equipment_status: equipment ' || p_equipment_id || ' was not found.');
  WHEN e_check_violated THEN
    ROLLBACK TO SAVEPOINT sp_set_status_start;
    RAISE_APPLICATION_ERROR(-20203, 'sp_set_equipment_status: status ' || p_status ||
      ' is not allowed. Use OPERATIONAL, INSPECTION_OVERDUE, UNDER_REPAIR or OUT_OF_SERVICE.');
  WHEN OTHERS THEN
    ROLLBACK TO SAVEPOINT sp_set_status_start;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20209, 'sp_set_equipment_status failed: ' || SQLERRM);
END sp_set_equipment_status;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'SP_SET_EQUIPMENT_STATUS';
SELECT name, line, text FROM user_errors WHERE name = 'SP_SET_EQUIPMENT_STATUS';
