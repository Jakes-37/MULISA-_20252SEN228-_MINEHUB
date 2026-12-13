-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 12_sqli_tests.sql
-- Run as: mh_viewer (parts 1 to 4) then jakes_admin (part 5) in b_20252sen228_jakes_minehub_db
-- Purpose: attack the unsafe procedure, then show that the safe procedure resists the same attacks.
-- Parts 1 to 4: run on the mh_viewer connection. Part 5: run on jakes_admin.
-- Take one screenshot per part (connection name, PDB and clock visible).

SET SERVEROUTPUT ON

---------------------------------------------------------------
-- PART 1. mh_viewer has no right to read the tables directly (expected ORA-00942 for both)
---------------------------------------------------------------
SELECT * FROM jakes_admin.mines;
SELECT * FROM jakes_admin.equipment;

---------------------------------------------------------------
-- PART 2. UNSAFE procedure
---------------------------------------------------------------
-- 2a Normal use: 1 row (EQ-001)
BEGIN jakes_admin.sp_find_equipment_unsafe('EQ-001'); END;
/
-- 2b Attack 1, always-true condition: returns ALL 200 machines (first 10 printed)
BEGIN jakes_admin.sp_find_equipment_unsafe(q'[X' OR '1'='1]'); END;
/
-- 2c Attack 2, UNION: reads the MINES table that this user cannot read directly (the 8 mines are printed)
BEGIN jakes_admin.sp_find_equipment_unsafe(q'[X' UNION SELECT mine_code, mine_name FROM mines --]'); END;
/

---------------------------------------------------------------
-- PART 3. SAFE procedure, same attacks. All attacks FAIL.
---------------------------------------------------------------
-- 3a Normal use: 1 row (EQ-001)
BEGIN jakes_admin.sp_find_equipment_safe('EQ-001'); END;
/
-- 3b Attack 1: bind variable treats the text as a code, so 0 rows
BEGIN jakes_admin.sp_find_equipment_safe(q'[X' OR '1'='1]'); END;
/
-- 3c Attack 2: rejected by the length check (ORA-20930)
BEGIN jakes_admin.sp_find_equipment_safe(q'[X' UNION SELECT mine_code, mine_name FROM mines --]'); END;
/

---------------------------------------------------------------
-- PART 4. Injection through the ORDER BY name
---------------------------------------------------------------
-- 4a Allowed column: works
BEGIN jakes_admin.sp_find_equipment_safe('EQ-001', 'risk_score'); END;
/
-- 4b Injected text in the column name: rejected (ORA-20931)
BEGIN jakes_admin.sp_find_equipment_safe('EQ-001', 'risk_score; DROP TABLE mines'); END;
/
-- 4c A valid column name that is not on the whitelist: rejected (ORA-20931)
BEGIN jakes_admin.sp_find_equipment_safe('EQ-001', 'purchase_date'); END;
/

---------------------------------------------------------------
-- PART 5. Run on jakes_admin: remove the vulnerable procedure and confirm
---------------------------------------------------------------
-- DROP PROCEDURE sp_find_equipment_unsafe;
-- SELECT object_name FROM user_objects WHERE object_name LIKE 'SP\_FIND\_EQUIPMENT%' ESCAPE '\';
-- Expected after the drop: only SP_FIND_EQUIPMENT_SAFE remains.
