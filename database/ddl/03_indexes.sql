-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 03_indexes.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Run AFTER the data is loaded (07_load_tables.sql): the execution plan needs real rows.
-- All indexes are stored in the index tablespace minehub_idx.
-- Primary key and unique indexes were already placed in minehub_idx by 02_constraints.sql.

SET LINESIZE 200
SET PAGESIZE 100

---------------------------------------------------------------
-- A. Foreign key indexes
---------------------------------------------------------------
-- fk_mines_mine_types: joins mines to mine_types, and a delete on mine_types scans mines
CREATE INDEX idx_mines_mine_type ON mines (mine_type) TABLESPACE minehub_idx;

-- fk_equipment_mines: lists machines of a mine, and protects deletes on mines
CREATE INDEX idx_equipment_mine_id ON equipment (mine_id) TABLESPACE minehub_idx;

-- fk_equipment_inspections_equipment: already covered by the first column of
-- uq_equipment_inspections_equip_date (equipment_id, inspection_date), so no extra index.

-- fk_safety_incidents_equipment: SET NULL on delete would otherwise scan all incidents
CREATE INDEX idx_incidents_equipment_id ON safety_incidents (equipment_id) TABLESPACE minehub_idx;

-- fk_grafana_alert_logs_equipment: CASCADE delete would otherwise scan all alerts
CREATE INDEX idx_alerts_equipment_id ON grafana_alert_logs (equipment_id) TABLESPACE minehub_idx;

---------------------------------------------------------------
-- B. Composite indexes
---------------------------------------------------------------
-- fk_safety_incidents_mines + reports of incidents per mine over time (leading column = mine_id)
CREATE INDEX idx_incidents_mine_date ON safety_incidents (mine_id, incident_date) TABLESPACE minehub_idx;

-- Frequent filter: failed inspections in a date range (used in the execution plan below)
-- created further down, after the "before" plan

---------------------------------------------------------------
-- C. Function-based index
---------------------------------------------------------------
-- Case-insensitive search of machines by name: WHERE UPPER(equipment_name) = 'CRUSHER 003'
CREATE INDEX idx_equipment_upper_name ON equipment (UPPER(equipment_name)) TABLESPACE minehub_idx;

-- Alerts are read by level and status on the dashboard
CREATE INDEX idx_alerts_level_status ON grafana_alert_logs (alert_level, alert_status) TABLESPACE minehub_idx;

---------------------------------------------------------------
-- D. Execution plan BEFORE and AFTER one index
--    Query: failed inspections since June 2026
---------------------------------------------------------------
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);

EXPLAIN PLAN SET STATEMENT_ID = 'before_idx' FOR
SELECT inspection_id, equipment_id, inspection_date
FROM equipment_inspections
WHERE result_status = 'CRITICAL_FAIL'
  AND inspection_date >= DATE '2026-06-01';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before_idx', 'BASIC +COST'));

-- Composite index on the two filtered columns
CREATE INDEX idx_inspections_status_date
  ON equipment_inspections (result_status, inspection_date) TABLESPACE minehub_idx;

EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);

EXPLAIN PLAN SET STATEMENT_ID = 'after_idx' FOR
SELECT inspection_id, equipment_id, inspection_date
FROM equipment_inspections
WHERE result_status = 'CRITICAL_FAIL'
  AND inspection_date >= DATE '2026-06-01';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after_idx', 'BASIC +COST'));

---------------------------------------------------------------
-- E. All indexes and their tablespace (they must be in MINEHUB_IDX)
---------------------------------------------------------------
SELECT table_name, index_name, tablespace_name, uniqueness
FROM user_indexes
WHERE table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS',
                     'SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
ORDER BY table_name, index_name;
