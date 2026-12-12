-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 09_cascade_tests.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: demonstrate every delete rule (Task 4) and the key update rule.
-- Every change is rolled back, so your data stays the same.

SET SERVEROUTPUT ON
SET LINESIZE 200

---------------------------------------------------------------
-- 1. NO ACTION: delete a mine that still has equipment and incidents
-- EXPECTED ERROR: ORA-02292 integrity constraint violated - child record found
---------------------------------------------------------------
DELETE FROM mines WHERE mine_code = 'MN-001';

---------------------------------------------------------------
-- 2. NO ACTION: delete a mine type that is used by mines
-- EXPECTED ERROR: ORA-02292 integrity constraint violated - child record found
---------------------------------------------------------------
DELETE FROM mine_types WHERE mine_type = 'SURFACE';

---------------------------------------------------------------
-- 3. Key update without ON UPDATE CASCADE (not available in Oracle)
-- EXPECTED ERROR: ORA-02292 integrity constraint violated - child record found
---------------------------------------------------------------
UPDATE mines SET mine_id = 99999 WHERE mine_code = 'MN-001';

ROLLBACK;

---------------------------------------------------------------
-- 4. CASCADE and SET NULL: delete one machine
--    - its inspections and alerts are deleted (ON DELETE CASCADE)
--    - its incidents stay, with equipment_id set to NULL (ON DELETE SET NULL)
---------------------------------------------------------------
DECLARE
  v_eq           equipment.equipment_id%TYPE;
  v_code         equipment.equipment_code%TYPE;
  v_insp_before  NUMBER;
  v_insp_after   NUMBER;
  v_alert_before NUMBER;
  v_alert_after  NUMBER;
  v_inc_before   NUMBER;
  v_inc_after    NUMBER;
  v_null_before  NUMBER;
  v_null_after   NUMBER;
BEGIN
  -- pick a machine that has inspections, incidents and alerts
  SELECT equipment_id, equipment_code
    INTO v_eq, v_code
    FROM (SELECT e.equipment_id, e.equipment_code
            FROM equipment e
           WHERE EXISTS (SELECT 1 FROM equipment_inspections i WHERE i.equipment_id = e.equipment_id)
             AND EXISTS (SELECT 1 FROM safety_incidents s      WHERE s.equipment_id = e.equipment_id)
             AND EXISTS (SELECT 1 FROM grafana_alert_logs g    WHERE g.equipment_id = e.equipment_id)
           ORDER BY e.equipment_id)
   WHERE ROWNUM = 1;

  SELECT COUNT(*) INTO v_insp_before  FROM equipment_inspections WHERE equipment_id = v_eq;
  SELECT COUNT(*) INTO v_alert_before FROM grafana_alert_logs    WHERE equipment_id = v_eq;
  SELECT COUNT(*) INTO v_inc_before   FROM safety_incidents      WHERE equipment_id = v_eq;
  SELECT COUNT(*) INTO v_null_before  FROM safety_incidents      WHERE equipment_id IS NULL;

  DBMS_OUTPUT.PUT_LINE('Machine deleted: ' || v_code || ' (equipment_id ' || v_eq || ')');
  DBMS_OUTPUT.PUT_LINE('BEFORE: inspections=' || v_insp_before || ', alerts=' || v_alert_before ||
                       ', incidents linked=' || v_inc_before ||
                       ', incidents with NULL equipment=' || v_null_before);

  DELETE FROM equipment WHERE equipment_id = v_eq;

  SELECT COUNT(*) INTO v_insp_after  FROM equipment_inspections WHERE equipment_id = v_eq;
  SELECT COUNT(*) INTO v_alert_after FROM grafana_alert_logs    WHERE equipment_id = v_eq;
  SELECT COUNT(*) INTO v_inc_after   FROM safety_incidents      WHERE equipment_id = v_eq;
  SELECT COUNT(*) INTO v_null_after  FROM safety_incidents      WHERE equipment_id IS NULL;

  DBMS_OUTPUT.PUT_LINE('AFTER:  inspections=' || v_insp_after || ', alerts=' || v_alert_after ||
                       ', incidents linked=' || v_inc_after ||
                       ', incidents with NULL equipment=' || v_null_after);
  DBMS_OUTPUT.PUT_LINE('CASCADE: inspections and alerts were deleted with the machine.');
  DBMS_OUTPUT.PUT_LINE('SET NULL: the ' || v_inc_before ||
                       ' incidents were kept, their equipment_id is now NULL.');

  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('Rolled back: all deleted and changed rows are restored.');
END;
/

---------------------------------------------------------------
-- 5. Proof that the rollback restored everything
---------------------------------------------------------------
SELECT (SELECT COUNT(*) FROM equipment)             AS equipment_rows,
       (SELECT COUNT(*) FROM equipment_inspections) AS inspection_rows,
       (SELECT COUNT(*) FROM safety_incidents)      AS incident_rows,
       (SELECT COUNT(*) FROM grafana_alert_logs)    AS alert_rows
FROM dual;

