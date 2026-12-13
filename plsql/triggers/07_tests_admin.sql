-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 07_tests_admin.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: (A) test the function with a fixed test date, (B) check that all Phase VI objects compiled,
--          (C) show that the administrator is exempt but still logged.
-- Run with F5 / Run Script. The employee tests are in 08_tests_employee.sql.

---------------------------------------------------------------
-- A. Function tests. Reference date fixed at Sunday 2026-12-13.
---------------------------------------------------------------
EXEC pkg_rule_control.set_test_date(DATE '2026-12-13');

-- Expected: Sunday, not a holiday -> NONE
SELECT TO_CHAR(DATE '2026-12-20','FMDay','NLS_DATE_LANGUAGE=ENGLISH') AS day_name, fn_dml_restriction(DATE '2026-12-20') AS result, 'NONE' AS expected FROM dual
UNION ALL
-- Wednesday -> WEEKDAY
SELECT TO_CHAR(DATE '2026-12-16','FMDay','NLS_DATE_LANGUAGE=ENGLISH'), fn_dml_restriction(DATE '2026-12-16'), 'WEEKDAY' FROM dual
UNION ALL
-- Friday and holiday -> HOLIDAY (holiday wins over weekday)
SELECT TO_CHAR(DATE '2026-12-25','FMDay','NLS_DATE_LANGUAGE=ENGLISH'), fn_dml_restriction(DATE '2026-12-25'), 'HOLIDAY' FROM dual
UNION ALL
-- Saturday and holiday -> HOLIDAY (holiday wins over weekend)
SELECT TO_CHAR(DATE '2026-12-26','FMDay','NLS_DATE_LANGUAGE=ENGLISH'), fn_dml_restriction(DATE '2026-12-26'), 'HOLIDAY' FROM dual
UNION ALL
-- 1 January 2027 is next year but inside the window (to 31 Jan 2027) -> HOLIDAY
SELECT TO_CHAR(DATE '2027-01-01','FMDay','NLS_DATE_LANGUAGE=ENGLISH'), fn_dml_restriction(DATE '2027-01-01'), 'HOLIDAY' FROM dual
UNION ALL
-- Saturday 1 May 2027 is a holiday but outside the window (after 31 Jan 2027) -> NONE
SELECT TO_CHAR(DATE '2027-05-01','FMDay','NLS_DATE_LANGUAGE=ENGLISH'), fn_dml_restriction(DATE '2027-05-01'), 'NONE' FROM dual;

-- Edge case: end of year. Reference date 31 December 2026, window runs to 31 January 2027.
EXEC pkg_rule_control.set_test_date(DATE '2026-12-31');
SELECT fn_reference_date AS reference_date,
       fn_dml_restriction(DATE '2027-01-02') AS jan_2_result, 'HOLIDAY' AS expected,
       (SELECT COUNT(*) FROM holidays
         WHERE holiday_date BETWEEN fn_reference_date AND LAST_DAY(ADD_MONTHS(fn_reference_date, 1))) AS holidays_in_window,
       2 AS expected_in_window
FROM dual;

-- Edge case: 31 January. ADD_MONTHS(31 Jan, 1) = 28 Feb 2027 -> window ends 28 Feb 2027 (includes Heroes Day, 1 Feb).
EXEC pkg_rule_control.set_test_date(DATE '2027-01-31');
SELECT fn_dml_restriction(DATE '2027-02-01') AS feb_1_result, 'HOLIDAY' AS expected FROM dual;

---------------------------------------------------------------
-- B. Everything compiled? (every row VALID, no rows in user_errors)
---------------------------------------------------------------
SELECT object_type, object_name, status
FROM user_objects
WHERE object_name IN ('FN_REFERENCE_DATE','FN_DML_RESTRICTION','PKG_RULE_CONTROL',
                      'TRG_MINES_RULE','TRG_EQUIPMENT_RULE','TRG_INCIDENTS_RULE','TRG_ALERTS_RULE',
                      'TRG_INSPECTIONS_COMPOUND')
ORDER BY object_type, object_name;
SELECT name, type, line, text FROM user_errors ORDER BY name, sequence;

---------------------------------------------------------------
-- C. Administrator is exempt: on a weekday the owner can still work, and it is logged.
---------------------------------------------------------------
EXEC pkg_rule_control.set_test_date(DATE '2026-12-16');   -- Wednesday
INSERT INTO mines (mine_code, mine_name, location) VALUES ('MN-902', 'Admin Test Mine', 'Kigali');
DELETE FROM mines WHERE mine_code = 'MN-902';
COMMIT;
SELECT audit_id, db_user, table_name, operation, result, reason
FROM dml_audit_log WHERE db_user = 'JAKES_ADMIN' ORDER BY audit_id DESC FETCH FIRST 2 ROWS ONLY;

-- Always clear the test date when you finish (it is global for all users until cleared).
EXEC pkg_rule_control.clear_test_date;
SELECT * FROM rule_settings;   -- must return no rows
