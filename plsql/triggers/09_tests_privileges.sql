-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 09_tests_privileges.sql
-- Run as: mh_viewer and mh_inspector in b_20252sen228_jakes_minehub_db
-- Purpose: a user without the required privilege is blocked.
-- These errors come from Oracle's privilege check, which happens before any trigger fires,
-- so they do not create audit rows. Run the first part on the mh_viewer connection,
-- the second part on the mh_inspector connection. Every error is EXPECTED.

---------------------------------------------------------------
-- Part 1: connected as MH_VIEWER (views only)
---------------------------------------------------------------
SELECT COUNT(*) FROM jakes_admin.vw_active_mines;                       -- works
INSERT INTO jakes_admin.mines (mine_code, mine_name, location) VALUES ('MN-903', 'No Rights', 'Kigali');  -- ORA-00942
SELECT * FROM jakes_admin.equipment;                                     -- ORA-00942
SELECT * FROM jakes_admin.dml_audit_log;                                 -- ORA-00942

---------------------------------------------------------------
-- Part 2: connected as MH_INSPECTOR (inspections insert only)
---------------------------------------------------------------
SELECT COUNT(*) FROM jakes_admin.equipment;                              -- works
DELETE FROM jakes_admin.equipment_inspections WHERE 1 = 0;               -- ORA-01031
UPDATE jakes_admin.mines SET status = 'CLOSED' WHERE mine_code = 'MN-001';  -- ORA-01031
INSERT INTO jakes_admin.mines (mine_code, mine_name, location) VALUES ('MN-903', 'No Rights', 'Kigali');  -- ORA-01031
