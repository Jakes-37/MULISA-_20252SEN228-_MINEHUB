-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 10_sqli_unsafe_demo.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- WARNING: DEMONSTRATION ONLY. This procedure is deliberately vulnerable to SQL injection.
-- It builds SQL by joining user text into the statement. It exists only to attack it in 12_sqli_tests.sql.
-- 12_sqli_tests.sql drops it at the end. Never leave it in a real database.

CREATE OR REPLACE PROCEDURE sp_find_equipment_unsafe (p_code IN VARCHAR2) IS
  v_sql  VARCHAR2(1000);
  v_cur  SYS_REFCURSOR;
  v_code VARCHAR2(100);
  v_name VARCHAR2(100);
  v_rows PLS_INTEGER := 0;
BEGIN
  v_sql := 'SELECT equipment_code, equipment_name FROM equipment WHERE equipment_code = ''' || p_code || '''';
  DBMS_OUTPUT.PUT_LINE('SQL executed: ' || v_sql);
  OPEN v_cur FOR v_sql;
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
END sp_find_equipment_unsafe;
/

-- The procedure runs with its owner's rights, so anyone who may execute it borrows the owner's access.
GRANT EXECUTE ON sp_find_equipment_unsafe TO mh_viewer_role;

SELECT object_name, status FROM user_objects WHERE object_name = 'SP_FIND_EQUIPMENT_UNSAFE';
SELECT name, text FROM user_errors WHERE name = 'SP_FIND_EQUIPMENT_UNSAFE';
