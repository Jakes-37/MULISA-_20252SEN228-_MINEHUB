-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 08_constraint_tests.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: prove that each constraint type rejects bad data (Task 3).
-- Every test marked "EXPECTED ERROR" must fail with the Oracle error shown in
-- the Script Output tab. Nothing here changes your data: all tests are rejected,
-- and the DEFAULT test is rolled back at the end.

SET LINESIZE 200
SET PAGESIZE 100

---------------------------------------------------------------
-- 1. PRIMARY KEY: duplicate mine_id
-- EXPECTED ERROR: ORA-00001 unique constraint (PK) violated
---------------------------------------------------------------
INSERT INTO mines (mine_id, mine_code, mine_name, location, mine_type, status)
SELECT MIN(mine_id), 'MN-900', 'Duplicate Key Test', 'Test', 'SURFACE', 'ACTIVE'
FROM mines;

---------------------------------------------------------------
-- 2. UNIQUE: source_udi already used by an existing inspection
-- EXPECTED ERROR: ORA-00001 unique constraint (UQ_EQUIPMENT_INSPECTIONS_SOURCE_UDI) violated
---------------------------------------------------------------
INSERT INTO equipment_inspections
  (equipment_id, inspection_date, inspector_code, result_status, source_udi)
SELECT MIN(equipment_id), DATE '2025-01-01', 'INS-001', 'PASSED', 1
FROM equipment;

---------------------------------------------------------------
-- 3. FOREIGN KEY: equipment that belongs to a mine that does not exist
-- EXPECTED ERROR: ORA-02291 integrity constraint (FK) violated - parent key not found
---------------------------------------------------------------
INSERT INTO equipment
  (equipment_code, mine_id, equipment_name, equipment_type, baseline_interval_days,
   risk_score, current_status, next_inspection_due)
VALUES
  ('EQ-900', 99999, 'Orphan Test', 'CRUSHER', 30, 50, 'OPERATIONAL', DATE '2027-01-01');

---------------------------------------------------------------
-- 4. NOT NULL: mine without a name
-- EXPECTED ERROR: ORA-01400 cannot insert NULL into (MINES.MINE_NAME)
---------------------------------------------------------------
INSERT INTO mines (mine_code, mine_name, location, mine_type, status)
VALUES ('MN-901', NULL, 'Test', 'SURFACE', 'ACTIVE');

---------------------------------------------------------------
-- 5. CHECK (list of values): invalid mine status
-- EXPECTED ERROR: ORA-02290 check constraint (CK_MINES_STATUS) violated
---------------------------------------------------------------
INSERT INTO mines (mine_code, mine_name, location, mine_type, status)
VALUES ('MN-902', 'Bad Status Test', 'Test', 'SURFACE', 'OPEN');

---------------------------------------------------------------
-- 6. CHECK (range): risk_score above 100
-- EXPECTED ERROR: ORA-02290 check constraint (CK_EQUIPMENT_RISK_SCORE) violated
---------------------------------------------------------------
UPDATE equipment SET risk_score = 150 WHERE equipment_code = 'EQ-001';

---------------------------------------------------------------
-- 7. CHECK (rule between two columns): next due date before last inspection date
-- EXPECTED ERROR: ORA-02290 check constraint (CK_EQUIPMENT_NEXT_DUE) violated
---------------------------------------------------------------
UPDATE equipment
   SET next_inspection_due = last_inspection_date - 1
 WHERE equipment_code = 'EQ-001';

---------------------------------------------------------------
-- 8. CHECK (alert level must match days overdue)
-- EXPECTED ERROR: ORA-02290 check constraint (CK_ALERTS_LEVEL_DAYS) violated
---------------------------------------------------------------
INSERT INTO grafana_alert_logs (equipment_id, alert_level, days_overdue)
SELECT MIN(equipment_id), 'WARNING', 30
FROM equipment;

---------------------------------------------------------------
-- 9. CHECK (negative value): injuries_count below 0
-- EXPECTED ERROR: ORA-02290 check constraint (CK_INCIDENTS_INJURIES) violated
---------------------------------------------------------------
INSERT INTO safety_incidents
  (mine_id, incident_date, severity_level, incident_category, injuries_count, description, data_source)
SELECT MIN(mine_id), TRUNC(SYSDATE), 'LOW', 'OVERHEATING', -1, 'Negative injuries test', 'SYNTHETIC'
FROM mines;

---------------------------------------------------------------
-- 10. DEFAULT: leave out mine_type and status, Oracle fills them in
-- EXPECTED RESULT: success, mine_type = SURFACE and status = ACTIVE. Then ROLLBACK.
---------------------------------------------------------------
INSERT INTO mines (mine_code, mine_name, location)
VALUES ('MN-903', 'Default Test Mine', 'Test');

SELECT mine_code, mine_type, status FROM mines WHERE mine_code = 'MN-903';

ROLLBACK;

SELECT COUNT(*) AS mn_903_after_rollback FROM mines WHERE mine_code = 'MN-903';

---------------------------------------------------------------
-- 11. Status of all constraints (name, type, table, status, validated)
-- C = check or not null, P = primary key, R = foreign key, U = unique
---------------------------------------------------------------
SELECT constraint_name, constraint_type, table_name, status, validated
FROM user_constraints
WHERE table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS',
                     'SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
ORDER BY table_name, constraint_type, constraint_name;

-- Summary: every constraint must be ENABLED and VALIDATED
SELECT status, validated, COUNT(*) AS constraints_count
FROM user_constraints
WHERE table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS',
                     'SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
GROUP BY status, validated;

-- Must return no rows: no system-generated names
SELECT constraint_name, table_name
FROM user_constraints
WHERE constraint_name LIKE 'SYS\_C%' ESCAPE '\';

