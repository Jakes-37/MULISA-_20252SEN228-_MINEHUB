-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 08_tests_employee.sql
-- Run as: mh_employee in b_20252sen228_jakes_minehub_db
-- Purpose: tests for the weekday/holiday rule, run as MH_EMPLOYEE.
-- The tables belong to jakes_admin, so every name is written as jakes_admin.<table>.
-- Use TWO worksheets: jakes_admin (to set the test date) and mh_employee (to run the tests).
-- Before each block run the SET line in the jakes_admin worksheet, then run the block here.
-- Every error below is EXPECTED. Take one screenshot per block (connection name, PDB and clock visible).

---------------------------------------------------------------
-- BLOCK 1. Weekday. In jakes_admin run:  EXEC pkg_rule_control.set_test_date(DATE '2026-12-16');  (Wednesday)
---------------------------------------------------------------
-- 1a INSERT, expected ORA-20901
INSERT INTO jakes_admin.mines (mine_code, mine_name, location) VALUES ('MN-901', 'Phase6 Test Mine', 'Kigali');
-- 1b UPDATE, expected ORA-20901
UPDATE jakes_admin.mines SET mine_name = mine_name WHERE mine_code = 'MN-001';
-- 1c DELETE, expected ORA-20901
DELETE FROM jakes_admin.mines WHERE mine_code = 'MN-001';
-- 1d INSERT on the table with the compound trigger, expected ORA-20901
INSERT INTO jakes_admin.equipment_inspections (equipment_id, inspection_date, inspector_code, result_status)
SELECT MIN(equipment_id), DATE '2026-12-20', 'INSP-TEST', 'PASSED' FROM jakes_admin.equipment;

---------------------------------------------------------------
-- BLOCK 2. Holiday on a weekend. In jakes_admin run:  EXEC pkg_rule_control.set_test_date(DATE '2026-12-26');  (Saturday, Boxing Day)
---------------------------------------------------------------
-- 2a INSERT, expected ORA-20902 (holiday message, even though it is a weekend)
INSERT INTO jakes_admin.mines (mine_code, mine_name, location) VALUES ('MN-901', 'Phase6 Test Mine', 'Kigali');
-- 2b INSERT on the compound-trigger table, expected ORA-20902
INSERT INTO jakes_admin.equipment_inspections (equipment_id, inspection_date, inspector_code, result_status)
SELECT MIN(equipment_id), DATE '2026-12-20', 'INSP-TEST', 'PASSED' FROM jakes_admin.equipment;

---------------------------------------------------------------
-- BLOCK 3. Weekend, not a holiday. In jakes_admin run:  EXEC pkg_rule_control.set_test_date(DATE '2026-12-20');  (Sunday)
-- Everything here must SUCCEED and the data is cleaned up at the end.
---------------------------------------------------------------
INSERT INTO jakes_admin.mines (mine_code, mine_name, location) VALUES ('MN-901', 'Phase6 Test Mine', 'Kigali');
UPDATE jakes_admin.mines SET mine_name = 'Phase6 Test Mine (edited)' WHERE mine_code = 'MN-901';
INSERT INTO jakes_admin.equipment_inspections (equipment_id, inspection_date, inspector_code, result_status)
SELECT MIN(equipment_id), DATE '2026-12-20', 'INSP-TEST', 'PASSED' FROM jakes_admin.equipment;
DELETE FROM jakes_admin.equipment_inspections WHERE inspector_code = 'INSP-TEST';
DELETE FROM jakes_admin.mines WHERE mine_code = 'MN-901';
COMMIT;

-- Employee cannot read the audit log or change the rule (expected ORA-00942 and ORA-06550/PLS-00201)
SELECT * FROM jakes_admin.dml_audit_log;
EXEC jakes_admin.pkg_rule_control.set_test_date(DATE '2026-12-20');

-- When finished, in jakes_admin run:  EXEC pkg_rule_control.clear_test_date;
