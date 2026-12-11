-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 02_constraints.sql


-- PRIMARY KEYS

ALTER TABLE mine_types            ADD CONSTRAINT pk_mine_types            PRIMARY KEY (mine_type)     ENABLE VALIDATE;
ALTER TABLE mines                 ADD CONSTRAINT pk_mines                 PRIMARY KEY (mine_id)       ENABLE VALIDATE;
ALTER TABLE equipment             ADD CONSTRAINT pk_equipment             PRIMARY KEY (equipment_id)  ENABLE VALIDATE;
ALTER TABLE equipment_inspections ADD CONSTRAINT pk_equipment_inspections PRIMARY KEY (inspection_id) ENABLE VALIDATE;
ALTER TABLE safety_incidents      ADD CONSTRAINT pk_safety_incidents      PRIMARY KEY (incident_id)   ENABLE VALIDATE;
ALTER TABLE grafana_alert_logs    ADD CONSTRAINT pk_grafana_alert_logs    PRIMARY KEY (alert_id)      ENABLE VALIDATE;


-- UNIQUE

ALTER TABLE mines     ADD CONSTRAINT uq_mines_mine_code           UNIQUE (mine_code)      ENABLE VALIDATE;
ALTER TABLE equipment ADD CONSTRAINT uq_equipment_equipment_code  UNIQUE (equipment_code) ENABLE VALIDATE;
-- Same machine cannot be inspected twice at the same moment:
ALTER TABLE equipment_inspections
  ADD CONSTRAINT uq_equipment_inspections_equip_date UNIQUE (equipment_id, inspection_date, inspector_code) ENABLE VALIDATE;

-- Each CSV reading (UDI 1 to 10000) is loaded once only:
ALTER TABLE equipment_inspections
  ADD CONSTRAINT uq_equipment_inspections_source_udi UNIQUE (source_udi) ENABLE VALIDATE;


-- FOREIGN KEYS  (rule chosen in the comment)

-- NO ACTION (default): a lookup type in use cannot be deleted
ALTER TABLE mines ADD CONSTRAINT fk_mines_mine_types
  FOREIGN KEY (mine_type) REFERENCES mine_types (mine_type) ENABLE VALIDATE;

-- NO ACTION: a mine that still has equipment cannot be deleted
ALTER TABLE equipment ADD CONSTRAINT fk_equipment_mines
  FOREIGN KEY (mine_id) REFERENCES mines (mine_id) ENABLE VALIDATE;

-- ON DELETE CASCADE: inspection history cannot exist without its machine
ALTER TABLE equipment_inspections ADD CONSTRAINT fk_equipment_inspections_equipment
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id) ON DELETE CASCADE ENABLE VALIDATE;

-- NO ACTION: incident history of a mine must never be lost
ALTER TABLE safety_incidents ADD CONSTRAINT fk_safety_incidents_mines
  FOREIGN KEY (mine_id) REFERENCES mines (mine_id) ENABLE VALIDATE;

-- ON DELETE SET NULL: incident stays on record if the machine is removed
ALTER TABLE safety_incidents ADD CONSTRAINT fk_safety_incidents_equipment
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id) ON DELETE SET NULL ENABLE VALIDATE;

-- ON DELETE CASCADE: an alert has no meaning without its machine
ALTER TABLE grafana_alert_logs ADD CONSTRAINT fk_grafana_alert_logs_equipment
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id) ON DELETE CASCADE ENABLE VALIDATE;


-- CHECK

ALTER TABLE mine_types ADD CONSTRAINT ck_mine_types_env_factor
  CHECK (env_severity_factor BETWEEN 1 AND 100) ENABLE VALIDATE;

ALTER TABLE mines ADD CONSTRAINT ck_mines_status
  CHECK (status IN ('ACTIVE','SUSPENDED','CLOSED')) ENABLE VALIDATE;
ALTER TABLE mines ADD CONSTRAINT ck_mines_mine_code
  CHECK (mine_code = UPPER(mine_code)) ENABLE VALIDATE;

ALTER TABLE equipment ADD CONSTRAINT ck_equipment_equipment_type
  CHECK (equipment_type IN ('HAUL_TRUCK','EXCAVATOR','VENTILATION_FAN','CRUSHER','DRILL_RIG','CONVEYOR_BELT')) ENABLE VALIDATE;
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_baseline_days
  CHECK (baseline_interval_days IN (7,15,30)) ENABLE VALIDATE;
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_risk_score
  CHECK (risk_score BETWEEN 1 AND 100) ENABLE VALIDATE;
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_current_status
  CHECK (current_status IN ('OPERATIONAL','INSPECTION_OVERDUE','UNDER_REPAIR','OUT_OF_SERVICE')) ENABLE VALIDATE;
ALTER TABLE equipment ADD CONSTRAINT ck_equipment_next_due
  CHECK (last_inspection_date IS NULL OR next_inspection_due >= last_inspection_date) ENABLE VALIDATE;

ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_result_status
  CHECK (result_status IN ('PASSED','MINOR_DEFECT','CRITICAL_FAIL')) ENABLE VALIDATE;
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_temperature
  CHECK (telemetry_temperature_c BETWEEN -50 AND 300) ENABLE VALIDATE;
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_rpm
  CHECK (rotational_speed_rpm > 0) ENABLE VALIDATE;
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_torque
  CHECK (torque_nm >= 0) ENABLE VALIDATE;
ALTER TABLE equipment_inspections ADD CONSTRAINT ck_inspections_tool_wear
  CHECK (tool_wear_min >= 0) ENABLE VALIDATE;

ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_severity
  CHECK (severity_level IN ('LOW','MEDIUM','HIGH','CRITICAL')) ENABLE VALIDATE;
ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_category
  CHECK (incident_category IN ('MECHANICAL_FAILURE','ELECTRICAL_HAZARD','STRUCTURAL_DEFECT','OPERATOR_ERROR','OVERHEATING')) ENABLE VALIDATE;
ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_injuries
  CHECK (injuries_count >= 0) ENABLE VALIDATE;
ALTER TABLE safety_incidents ADD CONSTRAINT ck_incidents_data_source
  CHECK (data_source IN ('SYNTHETIC','MSHA')) ENABLE VALIDATE;

ALTER TABLE grafana_alert_logs ADD CONSTRAINT ck_alerts_level
  CHECK (alert_level IN ('WARNING','CRITICAL')) ENABLE VALIDATE;
ALTER TABLE grafana_alert_logs ADD CONSTRAINT ck_alerts_status
  CHECK (alert_status IN ('ACTIVE','ACKNOWLEDGED','RESOLVED')) ENABLE VALIDATE;
-- alert_level is stored as a snapshot; this rule keeps it consistent with days_overdue
ALTER TABLE grafana_alert_logs ADD CONSTRAINT ck_alerts_level_days
  CHECK ((alert_level = 'WARNING'  AND days_overdue BETWEEN 1 AND 14)
      OR (alert_level = 'CRITICAL' AND days_overdue > 14)) ENABLE VALIDATE;


-- CHECK: status of all constraints 

SET LINESIZE 160 PAGESIZE 100
COLUMN constraint_name FORMAT A42
COLUMN table_name FORMAT A24
SELECT constraint_name,
       DECODE(constraint_type,'P','PRIMARY KEY','U','UNIQUE','R','FOREIGN KEY','C','CHECK/NOT NULL') AS ctype,
       table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('MINE_TYPES','MINES','EQUIPMENT','EQUIPMENT_INSPECTIONS','SAFETY_INCIDENTS','GRAFANA_ALERT_LOGS')
ORDER  BY table_name, constraint_type, constraint_name;

-- Must return 0 rows (no system-generated names)
SELECT constraint_name, table_name FROM user_constraints WHERE constraint_name LIKE 'SYS\_C%' ESCAPE '\';
