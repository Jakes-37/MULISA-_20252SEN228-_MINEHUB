-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 02_constraints.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: PRIMARY KEY, UNIQUE, CHECK and FOREIGN KEY constraints, all named.
--          Key indexes are stored in minehub_idx. Delete rules: see each FK.

---------------------------------------------------------------
-- MINE_TYPES
---------------------------------------------------------------
ALTER TABLE mine_types ADD CONSTRAINT pk_mine_types PRIMARY KEY (mine_type)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE mine_types ADD CONSTRAINT ck_mine_types_env_factor
  CHECK (env_severity_factor BETWEEN 1 AND 100);

---------------------------------------------------------------
-- MINES
---------------------------------------------------------------
ALTER TABLE mines ADD CONSTRAINT pk_mines PRIMARY KEY (mine_id)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE mines ADD CONSTRAINT uq_mines_mine_code UNIQUE (mine_code)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE mines ADD CONSTRAINT ck_mines_mine_code CHECK (mine_code = UPPER(mine_code));
ALTER TABLE mines ADD CONSTRAINT ck_mines_status CHECK (status IN ('ACTIVE','SUSPENDED','CLOSED'));
-- NO ACTION: a mine type in use cannot be deleted
ALTER TABLE mines ADD CONSTRAINT fk_mines_mine_types
  FOREIGN KEY (mine_type) REFERENCES mine_types (mine_type);

---------------------------------------------------------------
-- EQUIPMENT
---------------------------------------------------------------
ALTER TABLE equipment ADD CONSTRAINT pk_equipment PRIMARY KEY (equipment_id)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE equipment ADD CONSTRAINT uq_equipment_equipment_code UNIQUE (equipment_code)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_equipment_type CHECK
  (equipment_type IN ('HAUL_TRUCK','EXCAVATOR','VENTILATION_FAN','CRUSHER','DRILL_RIG','CONVEYOR_BELT'));
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_baseline_days CHECK (baseline_interval_days IN (7,15,30));
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_risk_score CHECK (risk_score BETWEEN 1 AND 100);
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_current_status CHECK
  (current_status IN ('OPERATIONAL','INSPECTION_OVERDUE','UNDER_REPAIR','OUT_OF_SERVICE'));
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_next_due CHECK
  (last_inspection_date IS NULL OR next_inspection_due >= last_inspection_date);
-- NO ACTION: a mine with equipment cannot be deleted
ALTER TABLE equipment ADD CONSTRAINT fk_equipment_mines
  FOREIGN KEY (mine_id) REFERENCES mines (mine_id);

---------------------------------------------------------------
-- EQUIPMENT_INSPECTIONS
---------------------------------------------------------------
ALTER TABLE equipment_inspections ADD CONSTRAINT pk_equipment_inspections PRIMARY KEY (inspection_id)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE equipment_inspections ADD CONSTRAINT uq_equipment_inspections_source_udi UNIQUE (source_udi)
  USING INDEX TABLESPACE minehub_idx;
-- one inspection per machine per day; this index also serves the equipment_id foreign key
ALTER TABLE equipment_inspections ADD CONSTRAINT uq_equipment_inspections_equip_date
  UNIQUE (equipment_id, inspection_date) USING INDEX TABLESPACE minehub_idx;
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_result_status CHECK
  (result_status IN ('PASSED','MINOR_DEFECT','CRITICAL_FAIL'));
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_temperature CHECK
  (telemetry_temperature_c BETWEEN -50 AND 300);
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_rpm CHECK (rotational_speed_rpm > 0);
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_torque CHECK (torque_nm >= 0);
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_tool_wear CHECK (tool_wear_min >= 0);
-- CASCADE: an inspection cannot exist without its machine
ALTER TABLE equipment_inspections ADD CONSTRAINT fk_equipment_inspections_equipment
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id) ON DELETE CASCADE;

---------------------------------------------------------------
-- SAFETY_INCIDENTS
---------------------------------------------------------------
ALTER TABLE safety_incidents ADD CONSTRAINT pk_safety_incidents PRIMARY KEY (incident_id)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_severity CHECK
  (severity_level IN ('LOW','MEDIUM','HIGH','CRITICAL'));
ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_category CHECK
  (incident_category IN ('MECHANICAL_FAILURE','ELECTRICAL_HAZARD','STRUCTURAL_DEFECT','OPERATOR_ERROR','OVERHEATING'));
ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_injuries CHECK (injuries_count >= 0);
ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_data_source CHECK (data_source IN ('SYNTHETIC','MSHA'));
-- NO ACTION: incident history must never be lost with its mine
ALTER TABLE safety_incidents ADD CONSTRAINT fk_safety_incidents_mines
  FOREIGN KEY (mine_id) REFERENCES mines (mine_id);
-- SET NULL: the incident stays on record if the machine is removed
ALTER TABLE safety_incidents ADD CONSTRAINT fk_safety_incidents_equipment
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id) ON DELETE SET NULL;

---------------------------------------------------------------
-- GRAFANA_ALERT_LOGS
---------------------------------------------------------------
ALTER TABLE grafana_alert_logs ADD CONSTRAINT pk_grafana_alert_logs PRIMARY KEY (alert_id)
  USING INDEX TABLESPACE minehub_idx;
ALTER TABLE grafana_alert_logs ADD CONSTRAINT ck_alerts_level CHECK (alert_level IN ('WARNING','CRITICAL'));
ALTER TABLE grafana_alert_logs ADD CONSTRAINT ck_alerts_status CHECK
  (alert_status IN ('ACTIVE','ACKNOWLEDGED','RESOLVED'));
ALTER TABLE grafana_alert_logs ADD CONSTRAINT ck_alerts_level_days CHECK
  ((alert_level = 'WARNING'  AND days_overdue BETWEEN 1 AND 14)
OR (alert_level = 'CRITICAL' AND days_overdue > 14));
-- CASCADE: an alert is meaningless without its machine
ALTER TABLE grafana_alert_logs ADD CONSTRAINT fk_grafana_alert_logs_equipment
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id) ON DELETE CASCADE;

---------------------------------------------------------------
-- Status of all constraints (every row must be ENABLED and VALIDATED)
---------------------------------------------------------------
SELECT constraint_name, constraint_type, table_name, status, validated
FROM user_constraints
WHERE table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS',
                     'SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
ORDER BY table_name, constraint_type, constraint_name;

-- Must return no rows: no system-generated names
SELECT constraint_name, table_name
FROM user_constraints
WHERE constraint_name LIKE 'SYS\_C%' ESCAPE '\';
