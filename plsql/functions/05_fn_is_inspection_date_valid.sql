-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 05_fn_is_inspection_date_valid.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: VALIDATION function. Returns 'Y' if a machine may be inspected on a date, otherwise 'N'.
-- 'N' when: machine or date is NULL, the machine does not exist, the date is in the future,
-- the date is before the purchase date, or the machine already has an inspection that day.
-- Called from: sp_record_inspection (before the INSERT).
-- Errors: -20141 unexpected error (an invalid input returns 'N' and raises nothing).

CREATE OR REPLACE FUNCTION fn_is_inspection_date_valid (p_equipment_id IN equipment.equipment_id%TYPE,
                                                        p_date         IN DATE)
  RETURN VARCHAR2 IS
  v_purchase equipment.purchase_date%TYPE;
  v_existing PLS_INTEGER;
BEGIN
  IF p_equipment_id IS NULL OR p_date IS NULL THEN
    RETURN 'N';
  END IF;
  IF TRUNC(p_date) > TRUNC(SYSDATE) THEN
    RETURN 'N';
  END IF;

  SELECT purchase_date INTO v_purchase FROM equipment WHERE equipment_id = p_equipment_id;
  IF v_purchase IS NOT NULL AND TRUNC(p_date) < TRUNC(v_purchase) THEN
    RETURN 'N';
  END IF;

  SELECT COUNT(*) INTO v_existing
    FROM equipment_inspections
   WHERE equipment_id = p_equipment_id
     AND inspection_date >= TRUNC(p_date)
     AND inspection_date <  TRUNC(p_date) + 1;
  IF v_existing > 0 THEN
    RETURN 'N';
  END IF;

  RETURN 'Y';
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 'N';
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20141, 'fn_is_inspection_date_valid failed: ' || SQLERRM);
END fn_is_inspection_date_valid;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'FN_IS_INSPECTION_DATE_VALID';
SELECT name, line, text FROM user_errors WHERE name = 'FN_IS_INSPECTION_DATE_VALID';
