-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 11_sqli_safe_fix.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: the safe version of the same lookup. Three layers of protection:
--   1. Input check: the code must be 1 to 30 characters.
--   2. Bind variable (:code) for the value: the text is data and can never become SQL.
--   3. DBMS_ASSERT plus a whitelist for the part that cannot be a bind variable (the ORDER BY column name).

CREATE OR REPLACE PROCEDURE sp_find_equipment_safe (p_code     IN VARCHAR2,
                                                    p_order_by IN VARCHAR2 DEFAULT 'EQUIPMENT_CODE') IS
  e_bad_name EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_bad_name, -44003);
  v_col  VARCHAR2(128);
  v_sql  VARCHAR2(1000);
  v_cur  SYS_REFCURSOR;
  v_code VARCHAR2(100);
  v_name VARCHAR2(100);
  v_rows PLS_INTEGER := 0;
BEGIN
  IF p_code IS NULL OR LENGTH(p_code) > 30 THEN
    RAISE_APPLICATION_ERROR(-20930, 'Equipment code must be 1 to 30 characters.');
  END IF;

  v_col := DBMS_ASSERT.SIMPLE_SQL_NAME(UPPER(p_order_by));
  IF v_col NOT IN ('EQUIPMENT_CODE', 'EQUIPMENT_NAME', 'RISK_SCORE') THEN
    RAISE_APPLICATION_ERROR(-20931, 'Sort column not allowed: ' || SUBSTR(p_order_by, 1, 30));
  END IF;

  v_sql := 'SELECT equipment_code, equipment_name FROM equipment WHERE equipment_code = :code ORDER BY ' || v_col;
  DBMS_OUTPUT.PUT_LINE('SQL executed: ' || v_sql);
  OPEN v_cur FOR v_sql USING p_code;
  LOOP
    FETCH v_cur INTO v_code, v_name;
    EXIT WHEN v_cur%NOTFOUND;
    v_rows := v_rows + 1;
    IF v_rows <= 10 THEN
      DBMS_OUTPUT.PUT_LINE('  ' || v_code || ' | ' || v_name);
    END IF;
  END LOOP;
  CLOSE v_cur;
  DBMS_OUTPUT.PUT_LINE('Rows returned: ' || v_rows);
EXCEPTION
  WHEN e_bad_name THEN
    RAISE_APPLICATION_ERROR(-20931, 'Invalid sort column name.');
END sp_find_equipment_safe;
/

GRANT EXECUTE ON sp_find_equipment_safe TO mh_viewer_role;

SELECT object_name, status FROM user_objects WHERE object_name = 'SP_FIND_EQUIPMENT_SAFE';
SELECT name, text FROM user_errors WHERE name = 'SP_FIND_EQUIPMENT_SAFE';
