-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 02_fn_get_env_factor.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: LOOKUP function. Returns the environment severity factor of the mine type where a machine works.
-- Called from: fn_calculate_rbi_score and reports.
-- Errors: -20111 machine not found, -20119 unexpected error.

CREATE OR REPLACE FUNCTION fn_get_env_factor (p_equipment_id IN equipment.equipment_id%TYPE)
  RETURN mine_types.env_severity_factor%TYPE IS
  v_factor mine_types.env_severity_factor%TYPE;
BEGIN
  SELECT mt.env_severity_factor
    INTO v_factor
    FROM equipment e
    JOIN mines m       ON m.mine_id = e.mine_id
    JOIN mine_types mt ON mt.mine_type = m.mine_type
   WHERE e.equipment_id = p_equipment_id;
  RETURN v_factor;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20111, 'fn_get_env_factor: equipment ' || p_equipment_id || ' was not found.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20119, 'fn_get_env_factor failed: ' || SQLERRM);
END fn_get_env_factor;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'FN_GET_ENV_FACTOR';
SELECT name, line, text FROM user_errors WHERE name = 'FN_GET_ENV_FACTOR';
