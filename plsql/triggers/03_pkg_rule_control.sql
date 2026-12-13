-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 03_pkg_rule_control.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: package with the rule enforcement, the autonomous audit logger and the admin-only test date.
-- log_attempt uses an AUTONOMOUS TRANSACTION: its COMMIT saves the audit row even when the
-- trigger then raises an error and Oracle cancels the user's statement.

CREATE OR REPLACE PACKAGE pkg_rule_control AS
  c_err_weekday CONSTANT PLS_INTEGER := -20901;
  c_err_holiday CONSTANT PLS_INTEGER := -20902;
  c_err_admin   CONSTANT PLS_INTEGER := -20910;

  FUNCTION is_exempt_user RETURN BOOLEAN;

  PROCEDURE log_attempt (p_table     IN VARCHAR2,
                         p_operation IN VARCHAR2,
                         p_result    IN VARCHAR2,
                         p_reason    IN VARCHAR2,
                         p_rows      IN NUMBER DEFAULT NULL);

  PROCEDURE log_allowed (p_table IN VARCHAR2, p_operation IN VARCHAR2, p_rows IN NUMBER DEFAULT NULL);

  PROCEDURE enforce_rule (p_table       IN VARCHAR2,
                          p_operation   IN VARCHAR2,
                          p_log_allowed IN BOOLEAN DEFAULT TRUE);

  PROCEDURE set_test_date (p_date IN DATE);
  PROCEDURE clear_test_date;
END pkg_rule_control;
/

CREATE OR REPLACE PACKAGE BODY pkg_rule_control AS

  FUNCTION is_exempt_user RETURN BOOLEAN IS
    v_count PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO v_count
    FROM rule_exempt_users
    WHERE username = SYS_CONTEXT('USERENV', 'SESSION_USER');
    RETURN v_count > 0;
  END is_exempt_user;

  PROCEDURE log_attempt (p_table     IN VARCHAR2,
                         p_operation IN VARCHAR2,
                         p_result    IN VARCHAR2,
                         p_reason    IN VARCHAR2,
                         p_rows      IN NUMBER DEFAULT NULL) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    INSERT INTO dml_audit_log (db_user, table_name, operation, result, rows_affected, reason, client_host)
    VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'), p_table, p_operation, p_result, p_rows,
            SUBSTR(p_reason, 1, 200), SUBSTR(SYS_CONTEXT('USERENV', 'HOST'), 1, 100));
    COMMIT;
  END log_attempt;

  PROCEDURE log_allowed (p_table IN VARCHAR2, p_operation IN VARCHAR2, p_rows IN NUMBER DEFAULT NULL) IS
  BEGIN
    IF is_exempt_user THEN
      log_attempt(p_table, p_operation, 'ALLOWED', 'Exempt user (owner or maintenance account)', p_rows);
    ELSE
      log_attempt(p_table, p_operation, 'ALLOWED', 'Weekend and not a public holiday', p_rows);
    END IF;
  END log_allowed;

  PROCEDURE enforce_rule (p_table       IN VARCHAR2,
                          p_operation   IN VARCHAR2,
                          p_log_allowed IN BOOLEAN DEFAULT TRUE) IS
    v_reason VARCHAR2(10);
    v_ref    DATE;
    v_name   holidays.holiday_name%TYPE;
    v_when   VARCHAR2(60);
  BEGIN
    IF is_exempt_user THEN
      IF p_log_allowed THEN
        log_allowed(p_table, p_operation);
      END IF;
      RETURN;
    END IF;

    v_reason := fn_dml_restriction;
    v_ref    := fn_reference_date;
    v_when   := TO_CHAR(v_ref, 'FMDay, DD Month YYYY', 'NLS_DATE_LANGUAGE=ENGLISH');

    IF v_reason = 'NONE' THEN
      IF p_log_allowed THEN
        log_allowed(p_table, p_operation);
      END IF;
    ELSIF v_reason = 'HOLIDAY' THEN
      SELECT MAX(holiday_name) INTO v_name FROM holidays WHERE holiday_date = v_ref;
      log_attempt(p_table, p_operation, 'DENIED', 'Public holiday: ' || v_name);
      RAISE_APPLICATION_ERROR(c_err_holiday,
        'MINEHUB rule: ' || p_operation || ' on ' || p_table || ' is denied. ' || v_when ||
        ' is a public holiday (' || v_name || '). Changes are allowed only on weekends that are not public holidays.');
    ELSE
      log_attempt(p_table, p_operation, 'DENIED', 'Weekday (Monday to Friday)');
      RAISE_APPLICATION_ERROR(c_err_weekday,
        'MINEHUB rule: ' || p_operation || ' on ' || p_table || ' is denied. ' || v_when ||
        ' is a weekday (Monday to Friday). Changes are allowed only on weekends that are not public holidays.');
    END IF;
  END enforce_rule;

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    IF NOT is_exempt_user THEN
      RAISE_APPLICATION_ERROR(c_err_admin, 'Only the administrator can set a test date.');
    END IF;
    MERGE INTO rule_settings s
    USING (SELECT 'TEST_DATE' AS setting_name FROM dual) d
    ON (s.setting_name = d.setting_name)
    WHEN MATCHED THEN UPDATE SET s.setting_date = TRUNC(p_date)
    WHEN NOT MATCHED THEN INSERT (setting_name, setting_date) VALUES (d.setting_name, TRUNC(p_date));
    COMMIT;
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    IF NOT is_exempt_user THEN
      RAISE_APPLICATION_ERROR(c_err_admin, 'Only the administrator can clear the test date.');
    END IF;
    DELETE FROM rule_settings WHERE setting_name = 'TEST_DATE';
    COMMIT;
  END clear_test_date;

END pkg_rule_control;
/

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PKG_RULE_CONTROL';
SELECT * FROM user_errors WHERE name = 'PKG_RULE_CONTROL';
