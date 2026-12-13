-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 11_grants.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: least privilege for the new subprograms. Employees and inspectors may call only the procedures they need.
-- The package (daily job, bulk refresh) stays with the administrator.
-- The weekday/holiday rule still applies to them: the Phase VI triggers check the login user, not the procedure owner.

GRANT EXECUTE ON sp_record_inspection    TO mh_inspector_role;
GRANT EXECUTE ON sp_record_inspection    TO mh_employee_role;
GRANT EXECUTE ON sp_register_incident    TO mh_employee_role;
GRANT EXECUTE ON sp_set_equipment_status TO mh_employee_role;
SELECT grantee, table_name, privilege FROM user_tab_privs_made
WHERE table_name IN ('SP_RECORD_INSPECTION','SP_REGISTER_INCIDENT','SP_SET_EQUIPMENT_STATUS')
ORDER BY table_name, grantee;
