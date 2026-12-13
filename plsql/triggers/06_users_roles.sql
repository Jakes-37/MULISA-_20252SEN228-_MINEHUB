-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 06_users_roles.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: security approach. Least privilege through roles; each user has only the role it needs.
--   mh_employee  : SELECT/INSERT/UPDATE/DELETE on the 5 operational tables (the weekday/holiday rule applies to this user)
--   mh_inspector : SELECT on mines and equipment, INSERT and SELECT on equipment_inspections only
--   mh_viewer    : SELECT on the reporting views only (for Grafana)
-- Nobody except jakes_admin can touch dml_audit_log, rule_settings, rule_exempt_users or the PL/SQL package.
-- Passwords below are for this exam project. Change them for any real use.

CREATE PROFILE mh_app_profile LIMIT
  FAILED_LOGIN_ATTEMPTS 5
  PASSWORD_LOCK_TIME 1
  PASSWORD_LIFE_TIME 90
  SESSIONS_PER_USER 5;

CREATE ROLE mh_employee_role;
CREATE ROLE mh_inspector_role;
CREATE ROLE mh_viewer_role;

GRANT CREATE SESSION TO mh_employee_role;
GRANT CREATE SESSION TO mh_inspector_role;
GRANT CREATE SESSION TO mh_viewer_role;

-- employee
GRANT SELECT, INSERT, UPDATE, DELETE ON mines                 TO mh_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON equipment             TO mh_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON equipment_inspections TO mh_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON safety_incidents      TO mh_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON grafana_alert_logs    TO mh_employee_role;
GRANT SELECT ON mine_types TO mh_employee_role;
GRANT SELECT ON holidays   TO mh_employee_role;
GRANT SELECT ON seq_mines                 TO mh_employee_role;
GRANT SELECT ON seq_equipment             TO mh_employee_role;
GRANT SELECT ON seq_equipment_inspections TO mh_employee_role;
GRANT SELECT ON seq_safety_incidents      TO mh_employee_role;
GRANT SELECT ON seq_grafana_alert_logs    TO mh_employee_role;

-- inspector
GRANT SELECT ON mines      TO mh_inspector_role;
GRANT SELECT ON equipment  TO mh_inspector_role;
GRANT SELECT, INSERT ON equipment_inspections TO mh_inspector_role;
GRANT SELECT ON seq_equipment_inspections TO mh_inspector_role;

-- viewer (views only)
GRANT SELECT ON vw_equipment_overview         TO mh_viewer_role;
GRANT SELECT ON vw_incident_summary_by_mine   TO mh_viewer_role;
GRANT SELECT ON vw_inspection_summary_by_type TO mh_viewer_role;
GRANT SELECT ON vw_grafana_overdue_alerts     TO mh_viewer_role;
GRANT SELECT ON vw_active_mines               TO mh_viewer_role;

CREATE USER mh_employee  IDENTIFIED BY Mh_Employee_2026  DEFAULT TABLESPACE minehub_data TEMPORARY TABLESPACE minehub_temp PROFILE mh_app_profile;
CREATE USER mh_inspector IDENTIFIED BY Mh_Inspector_2026 DEFAULT TABLESPACE minehub_data TEMPORARY TABLESPACE minehub_temp PROFILE mh_app_profile;
CREATE USER mh_viewer    IDENTIFIED BY Mh_Viewer_2026    DEFAULT TABLESPACE minehub_data TEMPORARY TABLESPACE minehub_temp PROFILE mh_app_profile;

GRANT mh_employee_role  TO mh_employee;
GRANT mh_inspector_role TO mh_inspector;
GRANT mh_viewer_role    TO mh_viewer;

-- Check
SELECT username, profile, account_status FROM dba_users WHERE username LIKE 'MH\_%' ESCAPE '\' ORDER BY username;
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee LIKE 'MH\_%' ESCAPE '\' ORDER BY grantee;
SELECT grantee, table_name, privilege FROM dba_tab_privs
WHERE grantee LIKE 'MH\_%' ESCAPE '\' ORDER BY grantee, table_name, privilege;

-- RESET (by hand, only if you must start over):
-- DROP USER mh_employee CASCADE; DROP USER mh_inspector CASCADE; DROP USER mh_viewer CASCADE;
-- DROP ROLE mh_employee_role; DROP ROLE mh_inspector_role; DROP ROLE mh_viewer_role;
-- DROP PROFILE mh_app_profile;
