-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 03_indexes.sql

SET LINESIZE 160 PAGESIZE 100


-- A. EXECUTION PLAN BEFORE (no index on result_status / inspection_date yet)
--    Query: critical failures of 2026, a typical report filter

EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'EQUIPMENT_INSPECTIONS');

EXPLAIN PLAN SET STATEMENT_ID = 'BEFORE_IDX' FOR
SELECT inspection_id, equipment_id, inspection_date, result_status
FROM   equipment_inspections
WHERE  result_status = 'CRITICAL_FAIL'
AND    inspection_date >= DATE '2026-01-01';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'BEFORE_IDX', 'BASIC +COST +ROWS'));

-- B. Move the indexes of the PK and UNIQUE constraints to MINEHUB_IDX
--    (Oracle created them in the default tablespace MINEHUB_DATA)

ALTER INDEX pk_mine_types                       REBUILD TABLESPACE minehub_idx;
ALTER INDEX pk_mines                            REBUILD TABLESPACE minehub_idx;
ALTER INDEX pk_equipment                        REBUILD TABLESPACE minehub_idx;
ALTER INDEX pk_equipment_inspections            REBUILD TABLESPACE minehub_idx;
ALTER INDEX pk_safety_incidents                 REBUILD TABLESPACE minehub_idx;
ALTER INDEX pk_grafana_alert_logs               REBUILD TABLESPACE minehub_idx;
ALTER INDEX uq_mines_mine_code                  REBUILD TABLESPACE minehub_idx;
ALTER INDEX uq_equipment_equipment_code         REBUILD TABLESPACE minehub_idx;
ALTER INDEX uq_equipment_inspections_equip_date REBUILD TABLESPACE minehub_idx;
ALTER INDEX uq_equipment_inspections_source_udi REBUILD TABLESPACE minehub_idx;

-- C. FOREIGN KEY indexes (all in MINEHUB_IDX)
-- fk_mines_mine_types: join MINES to MINE_TYPES, check before deleting a type
CREATE INDEX idx_mines_mine_type ON mines (mine_type) TABLESPACE minehub_idx;

-- fk_equipment_mines: list the machines of a mine, check before deleting a mine
CREATE INDEX idx_equipment_mine_id ON equipment (mine_id) TABLESPACE minehub_idx;

-- fk_equipment_inspections_equipment: already covered by the composite unique index
-- uq_equipment_inspections_equip_date (equipment_id is its first column), so a second
-- index on equipment_id alone would be a duplicate. It protects the CASCADE delete.

-- fk_safety_incidents_mines: incidents per mine, check before deleting a mine
CREATE INDEX idx_safety_incidents_mine_id ON safety_incidents (mine_id) TABLESPACE minehub_idx;

-- fk_safety_incidents_equipment: incidents per machine, needed by ON DELETE SET NULL
CREATE INDEX idx_safety_incidents_equipment_id ON safety_incidents (equipment_id) TABLESPACE minehub_idx;

-- fk_grafana_alert_logs_equipment: alerts per machine, needed by ON DELETE CASCADE
CREATE INDEX idx_grafana_alert_logs_equipment_id ON grafana_alert_logs (equipment_id) TABLESPACE minehub_idx;

-- D. Indexes for frequent searches

-- Overdue search: WHERE next_inspection_due < SYSDATE (Grafana view, daily procedure)
CREATE INDEX idx_equipment_next_due ON equipment (next_inspection_due) TABLESPACE minehub_idx;

-- COMPOSITE: reports filter by result and date together
CREATE INDEX idx_inspections_result_date ON equipment_inspections (result_status, inspection_date) TABLESPACE minehub_idx;

-- COMPOSITE: dashboards list the most severe and most recent incidents first
CREATE INDEX idx_incidents_severity_date ON safety_incidents (severity_level, incident_date) TABLESPACE minehub_idx;

-- FUNCTION-BASED: monthly incident summaries use TRUNC(incident_date, 'MM')
CREATE INDEX idx_incidents_month ON safety_incidents (TRUNC(incident_date, 'MM')) TABLESPACE minehub_idx;

-- Alerts: dashboard shows only ACTIVE alerts, newest first
CREATE INDEX idx_alerts_status_time ON grafana_alert_logs (alert_status, alert_timestamp) TABLESPACE minehub_idx;

-- E. EXECUTION PLAN AFTER (same query)

EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'EQUIPMENT_INSPECTIONS');

EXPLAIN PLAN SET STATEMENT_ID = 'AFTER_IDX' FOR
SELECT inspection_id, equipment_id, inspection_date, result_status
FROM   equipment_inspections
WHERE  result_status = 'CRITICAL_FAIL'
AND    inspection_date >= DATE '2026-01-01';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'AFTER_IDX', 'BASIC +COST +ROWS'));


-- F. List of my indexes and where they are stored 

COLUMN index_name FORMAT A42
COLUMN table_name FORMAT A24
COLUMN tablespace_name FORMAT A14
SELECT index_name, table_name, uniqueness, tablespace_name, status
FROM   user_indexes
WHERE  table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS','SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
ORDER  BY table_name, index_name;
