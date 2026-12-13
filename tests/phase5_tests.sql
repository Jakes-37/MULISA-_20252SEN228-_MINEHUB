-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: phase5_tests.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: tests for every Phase V function, procedure and package subprogram.
-- Each line prints PASS or FAIL with the expected and the actual value, so a reader can compare them.
-- Types of tests: N = normal input, E = edge case on a business-rule boundary, I = invalid input (must raise the listed error).
-- All data changes are rolled back at the end, so the database is unchanged. (Audit rows written by the
-- Phase VI triggers stay, by design: they are saved in an autonomous transaction.)
-- Run with F5 (Run Script). Save the Script Output as tests/phase5_test_results.txt and take a screenshot.
-- Do not put a comment after an EXEC line.

SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_eq1    equipment.equipment_id%TYPE;
  v_eq2    equipment.equipment_id%TYPE;
  v_eq3    equipment.equipment_id%TYPE;
  v_over   equipment.equipment_id%TYPE;
  v_mine   mines.mine_id%TYPE;
  v_other  mines.mine_id%TYPE;
  v_n      NUMBER;
  v_t1     VARCHAR2(100);
  v_t2     VARCHAR2(100);
  v_d      DATE;
  v_insp   equipment_inspections.inspection_id%TYPE;
  v_inc    safety_incidents.incident_id%TYPE;
  v_status equipment.current_status%TYPE;
  v_flagged PLS_INTEGER;
  v_alerts  PLS_INTEGER;
  v_rows    PLS_INTEGER;
  v_before  PLS_INTEGER;
  v_after   PLS_INTEGER;
  v_last_b  DATE;
  v_last_a  DATE;

  PROCEDURE check_result (p_name IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2) IS
  BEGIN
    IF p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN
      v_pass := v_pass + 1;
      DBMS_OUTPUT.PUT_LINE('PASS | ' || RPAD(p_name, 58) || '| expected: ' || p_expected || ' | actual: ' || p_actual);
    ELSE
      v_fail := v_fail + 1;
      DBMS_OUTPUT.PUT_LINE('FAIL | ' || RPAD(p_name, 58) || '| expected: ' || p_expected || ' | actual: ' || p_actual);
    END IF;
  END check_result;

  PROCEDURE expect_error (p_name IN VARCHAR2, p_code IN NUMBER, p_block IN VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_block;
    check_result(p_name, TO_CHAR(p_code), 'no error');
  EXCEPTION
    WHEN OTHERS THEN
      check_result(p_name, TO_CHAR(p_code), TO_CHAR(SQLCODE));
  END expect_error;
BEGIN
  -- test data: three machines that are not out of service, and a second mine
  SELECT MIN(equipment_id) INTO v_eq1 FROM equipment WHERE current_status <> pkg_minehub.c_status_out;
  SELECT MIN(equipment_id) INTO v_eq2 FROM equipment WHERE current_status <> pkg_minehub.c_status_out AND equipment_id > v_eq1;
  SELECT MIN(equipment_id) INTO v_eq3 FROM equipment WHERE current_status <> pkg_minehub.c_status_out AND equipment_id > v_eq2;
  SELECT mine_id INTO v_mine FROM equipment WHERE equipment_id = v_eq1;
  SELECT MIN(mine_id) INTO v_other FROM mines WHERE mine_id <> v_mine;
  DBMS_OUTPUT.PUT_LINE('Test machines: ' || v_eq1 || ', ' || v_eq2 || ', ' || v_eq3 || ' | mine ' || v_mine || ' | other mine ' || v_other);

  ---------------------------------------------------------------
  -- F1 fn_get_env_factor (lookup)
  ---------------------------------------------------------------
  SELECT mt.env_severity_factor INTO v_n
    FROM equipment e JOIN mines m ON m.mine_id = e.mine_id JOIN mine_types mt ON mt.mine_type = m.mine_type
   WHERE e.equipment_id = v_eq1;
  check_result('F1-N env factor equals the mine type value', TO_CHAR(v_n), TO_CHAR(fn_get_env_factor(v_eq1)));
  expect_error('F1-I unknown machine raises ORA-20111', -20111, 'DECLARE n NUMBER; BEGIN n := fn_get_env_factor(-1); END;');

  ---------------------------------------------------------------
  -- F2 fn_interval_for_score (calculation), boundaries 1, 39, 40, 69, 70, 100
  ---------------------------------------------------------------
  check_result('F2-E score 100 -> 7 days', '7',  TO_CHAR(fn_interval_for_score(100)));
  check_result('F2-E score 70 -> 7 days',  '7',  TO_CHAR(fn_interval_for_score(70)));
  check_result('F2-E score 69 -> 15 days', '15', TO_CHAR(fn_interval_for_score(69)));
  check_result('F2-E score 40 -> 15 days', '15', TO_CHAR(fn_interval_for_score(40)));
  check_result('F2-E score 39 -> 30 days', '30', TO_CHAR(fn_interval_for_score(39)));
  check_result('F2-E score 1 -> 30 days',  '30', TO_CHAR(fn_interval_for_score(1)));
  expect_error('F2-I score 0 raises ORA-20121',   -20121, 'DECLARE n NUMBER; BEGIN n := fn_interval_for_score(0); END;');
  expect_error('F2-I score 101 raises ORA-20121', -20121, 'DECLARE n NUMBER; BEGIN n := fn_interval_for_score(101); END;');
  expect_error('F2-I NULL score raises ORA-20121',-20121, 'DECLARE n NUMBER; BEGIN n := fn_interval_for_score(NULL); END;');

  ---------------------------------------------------------------
  -- F3 fn_calculate_rbi_score (calculation)
  ---------------------------------------------------------------
  v_n := fn_calculate_rbi_score(v_eq1);
  check_result('F3-N score of one machine is within 1..100', 'Y', CASE WHEN v_n BETWEEN 1 AND 100 THEN 'Y' ELSE 'N' END);
  SELECT COUNT(*) INTO v_n FROM equipment WHERE fn_calculate_rbi_score(equipment_id) NOT BETWEEN 1 AND 100;
  check_result('F3-E machines with a score outside 1..100', '0', TO_CHAR(v_n));
  expect_error('F3-I unknown machine raises ORA-20131', -20131, 'DECLARE n NUMBER; BEGIN n := fn_calculate_rbi_score(-1); END;');

  ---------------------------------------------------------------
  -- F4 fn_is_inspection_date_valid (validation)
  ---------------------------------------------------------------
  SELECT MAX(inspection_date) INTO v_d FROM equipment_inspections WHERE equipment_id = v_eq1;
  check_result('F4-N today (no inspection yet) is valid', 'Y', fn_is_inspection_date_valid(v_eq1, TRUNC(SYSDATE)));
  check_result('F4-E tomorrow is invalid', 'N', fn_is_inspection_date_valid(v_eq1, TRUNC(SYSDATE) + 1));
  check_result('F4-E day of an existing inspection is invalid', 'N', fn_is_inspection_date_valid(v_eq1, v_d));
  check_result('F4-I unknown machine is invalid', 'N', fn_is_inspection_date_valid(-1, TRUNC(SYSDATE)));
  check_result('F4-I NULL date is invalid', 'N', fn_is_inspection_date_valid(v_eq1, NULL));

  ---------------------------------------------------------------
  -- P1 sp_record_inspection
  ---------------------------------------------------------------
  sp_record_inspection(p_equipment_id => v_eq1, p_inspector_code => 'INSP-P5', p_result_status => 'PASSED', p_inspection_id => v_insp);
  check_result('P1-N inspection id is returned', 'Y', CASE WHEN v_insp IS NOT NULL THEN 'Y' ELSE 'N' END);
  SELECT TO_CHAR(last_inspection_date, 'YYYY-MM-DD'), current_status INTO v_t1, v_status FROM equipment WHERE equipment_id = v_eq1;
  check_result('P1-N last inspection date is today', TO_CHAR(SYSDATE, 'YYYY-MM-DD'), v_t1);
  check_result('P1-N status after a passed inspection', 'OPERATIONAL', v_status);
  SELECT TO_CHAR(next_inspection_due - TRUNC(SYSDATE)), TO_CHAR(baseline_interval_days) INTO v_t1, v_t2 FROM equipment WHERE equipment_id = v_eq1;
  check_result('P1-N next due = today + interval (days)', v_t2, v_t1);
  expect_error('P1-I same day again raises ORA-20101', -20101,
    q'[DECLARE i NUMBER; BEGIN sp_record_inspection(p_equipment_id => ]' || v_eq1 || q'[, p_inspector_code => 'INSP-P5', p_result_status => 'PASSED', p_inspection_id => i); END;]');
  expect_error('P1-I future date raises ORA-20101', -20101,
    q'[DECLARE i NUMBER; BEGIN sp_record_inspection(p_equipment_id => ]' || v_eq2 || q'[, p_inspector_code => 'INSP-P5', p_result_status => 'PASSED', p_inspection_date => TRUNC(SYSDATE) + 1, p_inspection_id => i); END;]');
  expect_error('P1-I unknown machine raises ORA-20101', -20101,
    q'[DECLARE i NUMBER; BEGIN sp_record_inspection(p_equipment_id => -1, p_inspector_code => 'INSP-P5', p_result_status => 'PASSED', p_inspection_id => i); END;]');
  expect_error('P1-I NULL inspector raises ORA-20101', -20101,
    q'[DECLARE i NUMBER; BEGIN sp_record_inspection(p_equipment_id => ]' || v_eq2 || q'[, p_inspector_code => NULL, p_result_status => 'PASSED', p_inspection_id => i); END;]');
  expect_error('P1-I bad result status raises ORA-20103', -20103,
    q'[DECLARE i NUMBER; BEGIN sp_record_inspection(p_equipment_id => ]' || v_eq2 || q'[, p_inspector_code => 'INSP-P5', p_result_status => 'BAD', p_inspection_id => i); END;]');
  sp_record_inspection(p_equipment_id => v_eq2, p_inspector_code => 'INSP-P5', p_result_status => 'CRITICAL_FAIL',
                       p_defect_notes => 'Phase V test', p_inspection_id => v_insp);
  SELECT current_status INTO v_status FROM equipment WHERE equipment_id = v_eq2;
  check_result('P1-E critical failure puts the machine under repair', 'UNDER_REPAIR', v_status);

  ---------------------------------------------------------------
  -- P2 sp_register_incident (machine v_eq1 is OPERATIONAL after P1)
  ---------------------------------------------------------------
  sp_register_incident(p_mine_id => v_mine, p_equipment_id => v_eq1, p_severity_level => 'HIGH',
                       p_incident_category => 'OVERHEATING', p_injuries_count => 1,
                       p_description => 'Phase V test incident', p_incident_id => v_inc);
  check_result('P2-N incident id is returned', 'Y', CASE WHEN v_inc IS NOT NULL THEN 'Y' ELSE 'N' END);
  SELECT current_status, TO_CHAR(next_inspection_due, 'YYYY-MM-DD') INTO v_status, v_t1 FROM equipment WHERE equipment_id = v_eq1;
  check_result('P2-N HIGH incident forces re-inspection (status)', 'INSPECTION_OVERDUE', v_status);
  check_result('P2-N HIGH incident forces re-inspection (due today)', TO_CHAR(SYSDATE, 'YYYY-MM-DD'), v_t1);
  sp_register_incident(p_mine_id => v_mine, p_severity_level => 'LOW', p_incident_category => 'OPERATOR_ERROR',
                       p_description => 'Phase V test, no machine', p_incident_id => v_inc);
  check_result('P2-E incident without a machine is accepted', 'Y', CASE WHEN v_inc IS NOT NULL THEN 'Y' ELSE 'N' END);
  expect_error('P2-I machine of another mine raises ORA-20302', -20302,
    q'[DECLARE i NUMBER; BEGIN sp_register_incident(p_mine_id => ]' || v_other || q'[, p_equipment_id => ]' || v_eq1 ||
    q'[, p_severity_level => 'LOW', p_incident_category => 'OPERATOR_ERROR', p_description => 'x', p_incident_id => i); END;]');
  expect_error('P2-I unknown mine raises ORA-20301', -20301,
    q'[DECLARE i NUMBER; BEGIN sp_register_incident(p_mine_id => 999999, p_severity_level => 'LOW', p_incident_category => 'OPERATOR_ERROR', p_description => 'x', p_incident_id => i); END;]');
  expect_error('P2-I unknown machine raises ORA-20303', -20303,
    q'[DECLARE i NUMBER; BEGIN sp_register_incident(p_mine_id => ]' || v_mine || q'[, p_equipment_id => -1, p_severity_level => 'LOW', p_incident_category => 'OPERATOR_ERROR', p_description => 'x', p_incident_id => i); END;]');
  expect_error('P2-I bad severity raises ORA-20304', -20304,
    q'[DECLARE i NUMBER; BEGIN sp_register_incident(p_mine_id => ]' || v_mine || q'[, p_severity_level => 'EXTREME', p_incident_category => 'OPERATOR_ERROR', p_description => 'x', p_incident_id => i); END;]');
  expect_error('P2-I negative injuries raises ORA-20304', -20304,
    q'[DECLARE i NUMBER; BEGIN sp_register_incident(p_mine_id => ]' || v_mine || q'[, p_severity_level => 'LOW', p_incident_category => 'OPERATOR_ERROR', p_injuries_count => -1, p_description => 'x', p_incident_id => i); END;]');

  ---------------------------------------------------------------
  -- P3 sp_set_equipment_status (IN OUT parameter)
  ---------------------------------------------------------------
  v_status := 'UNDER_REPAIR';
  sp_set_equipment_status(v_eq1, v_status);
  check_result('P3-N UNDER_REPAIR is applied as requested', 'UNDER_REPAIR', v_status);
  SELECT MIN(equipment_id) INTO v_over FROM equipment
   WHERE next_inspection_due < TRUNC(SYSDATE) AND current_status <> pkg_minehub.c_status_out;
  IF v_over IS NOT NULL THEN
    v_status := 'OPERATIONAL';
    sp_set_equipment_status(v_over, v_status);
    check_result('P3-E overdue machine cannot become OPERATIONAL', 'INSPECTION_OVERDUE', v_status);
  END IF;
  expect_error('P3-I status BROKEN raises ORA-20203', -20203,
    q'[DECLARE s VARCHAR2(25) := 'BROKEN'; BEGIN sp_set_equipment_status(]' || v_eq3 || q'[, s); END;]');
  expect_error('P3-I NULL status raises ORA-20201', -20201,
    q'[DECLARE s VARCHAR2(25) := NULL; BEGIN sp_set_equipment_status(]' || v_eq3 || q'[, s); END;]');
  expect_error('P3-I unknown machine raises ORA-20202', -20202,
    q'[DECLARE s VARCHAR2(25) := 'OPERATIONAL'; BEGIN sp_set_equipment_status(-1, s); END;]');

  ---------------------------------------------------------------
  -- P4 sp_process_overdue_inspections
  ---------------------------------------------------------------
  sp_process_overdue_inspections(v_flagged, v_alerts);
  check_result('P4-N counts are returned (not negative)', 'Y', CASE WHEN v_flagged >= 0 AND v_alerts >= 0 THEN 'Y' ELSE 'N' END);
  SELECT COUNT(*) INTO v_n FROM equipment WHERE next_inspection_due < TRUNC(SYSDATE) AND current_status = 'OPERATIONAL';
  check_result('P4-N OPERATIONAL machines that are overdue after the run', '0', TO_CHAR(v_n));
  sp_process_overdue_inspections(v_flagged, v_alerts);
  check_result('P4-E second run creates no new alerts', '0', TO_CHAR(v_alerts));

  ---------------------------------------------------------------
  -- K1 package pkg_minehub
  ---------------------------------------------------------------
  SELECT COUNT(*) INTO v_n FROM equipment WHERE current_status <> 'OUT_OF_SERVICE';
  pkg_minehub.refresh_all_risk_scores(25, v_rows);
  check_result('K1-N refresh updates every machine in service', TO_CHAR(v_n), TO_CHAR(v_rows));
  pkg_minehub.refresh_all_risk_scores(1000, v_rows);
  check_result('K1-E batch size 1000 (maximum) is accepted', TO_CHAR(v_n), TO_CHAR(v_rows));
  expect_error('K1-I batch size 0 raises ORA-20501', -20501, 'DECLARE r PLS_INTEGER; BEGIN pkg_minehub.refresh_all_risk_scores(0, r); END;');
  expect_error('K1-I batch size 1001 raises ORA-20501', -20501, 'DECLARE r PLS_INTEGER; BEGIN pkg_minehub.refresh_all_risk_scores(1001, r); END;');
  SELECT COUNT(*) INTO v_n FROM equipment WHERE next_inspection_due < TRUNC(SYSDATE) AND current_status <> 'OUT_OF_SERVICE';
  check_result('K1-N count_overdue for all mines', TO_CHAR(v_n), TO_CHAR(pkg_minehub.count_overdue));
  expect_error('K1-I count_overdue unknown mine raises ORA-20511', -20511, 'DECLARE n PLS_INTEGER; BEGIN n := pkg_minehub.count_overdue(999999); END;');

  ---------------------------------------------------------------
  -- T1 transaction proof: a failure part-way leaves the data unchanged
  ---------------------------------------------------------------
  SELECT COUNT(*) INTO v_before FROM equipment_inspections WHERE equipment_id = v_eq3;
  SELECT last_inspection_date INTO v_last_b FROM equipment WHERE equipment_id = v_eq3;
  SAVEPOINT before_two_steps;
  BEGIN
    sp_record_inspection(p_equipment_id => v_eq3, p_inspector_code => 'INSP-P5', p_result_status => 'PASSED', p_inspection_id => v_insp);
    sp_record_inspection(p_equipment_id => v_eq3, p_inspector_code => 'INSP-P5', p_result_status => 'PASSED', p_inspection_id => v_insp);
    check_result('T1 second step should have failed', 'error', 'no error');
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK TO SAVEPOINT before_two_steps;
  END;
  SELECT COUNT(*) INTO v_after FROM equipment_inspections WHERE equipment_id = v_eq3;
  SELECT last_inspection_date INTO v_last_a FROM equipment WHERE equipment_id = v_eq3;
  check_result('T1 inspections of the machine are unchanged', TO_CHAR(v_before), TO_CHAR(v_after));
  check_result('T1 last inspection date is unchanged', NVL(TO_CHAR(v_last_b, 'YYYY-MM-DD'), 'NULL'),
               NVL(TO_CHAR(v_last_a, 'YYYY-MM-DD'), 'NULL'));

  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('----------------------------------------');
  DBMS_OUTPUT.PUT_LINE('PASSED: ' || v_pass || '   FAILED: ' || v_fail || '   (all test data rolled back)');
END;
/
