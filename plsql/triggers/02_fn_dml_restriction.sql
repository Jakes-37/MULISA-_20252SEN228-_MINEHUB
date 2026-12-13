-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 02_fn_dml_restriction.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: functions that decide whether a date is blocked (weekday or holiday).
-- fn_reference_date : today, or the admin's TEST_DATE when one is set (used for testing).
-- fn_dml_restriction: returns 'HOLIDAY', 'WEEKDAY' or 'NONE' for a date (default: reference date).
--   Holiday counts only when it lies in the upcoming-month window:
--   from the reference date to the last day of the next month. LAST_DAY(ADD_MONTHS(...))
--   handles the end of a month and the change from December to January automatically.
--   Weekday test uses TRUNC(date,'IW') (Monday of the ISO week), so it does not depend on NLS language.

CREATE OR REPLACE FUNCTION fn_reference_date RETURN DATE IS
  v_test DATE;
BEGIN
  SELECT MAX(setting_date) INTO v_test
  FROM rule_settings
  WHERE setting_name = 'TEST_DATE';
  RETURN TRUNC(NVL(v_test, SYSDATE));
EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20900, 'fn_reference_date failed: ' || SQLERRM);
END fn_reference_date;
/

CREATE OR REPLACE FUNCTION fn_dml_restriction (p_date IN DATE DEFAULT NULL) RETURN VARCHAR2 IS
  v_anchor DATE;
  v_day    DATE;
  v_count  PLS_INTEGER;
BEGIN
  v_anchor := fn_reference_date;
  v_day    := TRUNC(NVL(p_date, v_anchor));

  SELECT COUNT(*) INTO v_count
  FROM holidays
  WHERE holiday_date = v_day
    AND holiday_date BETWEEN v_anchor AND LAST_DAY(ADD_MONTHS(v_anchor, 1));

  IF v_count > 0 THEN
    RETURN 'HOLIDAY';
  END IF;

  IF (v_day - TRUNC(v_day, 'IW')) <= 4 THEN   -- 0 = Monday ... 4 = Friday
    RETURN 'WEEKDAY';
  END IF;

  RETURN 'NONE';
EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20900, 'fn_dml_restriction failed: ' || SQLERRM);
END fn_dml_restriction;
/

SELECT object_name, object_type, status FROM user_objects
WHERE object_name IN ('FN_REFERENCE_DATE','FN_DML_RESTRICTION');
SELECT * FROM user_errors WHERE name IN ('FN_REFERENCE_DATE','FN_DML_RESTRICTION');
