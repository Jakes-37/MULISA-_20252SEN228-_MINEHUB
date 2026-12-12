
-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 01_create_tables.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db


---------------------------------------------------------------
-- Sequences (primary keys use DEFAULT seq.NEXTVAL)
---------------------------------------------------------------
CREATE SEQUENCE seq_mines               START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_equipment           START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_equipment_inspections START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_safety_incidents    START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_grafana_alert_logs  START WITH 1 INCREMENT BY 1 NOCACHE;

---------------------------------------------------------------
-- 1. MINE_TYPES (lookup: removes the mine_type -> severity factor dependency from MINES, 3NF)
---------------------------------------------------------------
CREATE TABLE mine_types (
  mine_type           VARCHAR2(20)  CONSTRAINT nn_mine_types_mine_type NOT NULL,
  type_description    VARCHAR2(100) CONSTRAINT nn_mine_types_type_description NOT NULL,
  env_severity_factor NUMBER(3)     CONSTRAINT nn_mine_types_env_factor NOT NULL
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- 2. MINES
---------------------------------------------------------------
CREATE TABLE mines (
  mine_id    NUMBER(10)    DEFAULT seq_mines.NEXTVAL CONSTRAINT nn_mines_mine_id NOT NULL,
  mine_code  VARCHAR2(20)  CONSTRAINT nn_mines_mine_code NOT NULL,
  mine_name  VARCHAR2(100) CONSTRAINT nn_mines_mine_name NOT NULL,
  location   VARCHAR2(100) CONSTRAINT nn_mines_location NOT NULL,
  mine_type  VARCHAR2(20)  DEFAULT 'SURFACE' CONSTRAINT nn_mines_mine_type NOT NULL,
  status     VARCHAR2(20)  DEFAULT 'ACTIVE'  CONSTRAINT nn_mines_status NOT NULL
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- 3. EQUIPMENT
---------------------------------------------------------------
CREATE TABLE equipment (
  equipment_id           NUMBER(10)    DEFAULT seq_equipment.NEXTVAL CONSTRAINT nn_equipment_equipment_id NOT NULL,
  equipment_code         VARCHAR2(30)  CONSTRAINT nn_equipment_equipment_code NOT NULL,
  mine_id                NUMBER(10)    CONSTRAINT nn_equipment_mine_id NOT NULL,
  equipment_name         VARCHAR2(100) CONSTRAINT nn_equipment_equipment_name NOT NULL,
  equipment_type         VARCHAR2(30)  CONSTRAINT nn_equipment_equipment_type NOT NULL,
  model_number           VARCHAR2(50),
  purchase_date          DATE,
  baseline_interval_days NUMBER(3)     CONSTRAINT nn_equipment_baseline_days NOT NULL,
  risk_score             NUMBER(3)     CONSTRAINT nn_equipment_risk_score NOT NULL,
  current_status         VARCHAR2(25)  DEFAULT 'OPERATIONAL' CONSTRAINT nn_equipment_current_status NOT NULL,
  last_inspection_date   DATE,
  next_inspection_due    DATE          CONSTRAINT nn_equipment_next_due NOT NULL
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- 4. EQUIPMENT_INSPECTIONS
---------------------------------------------------------------
CREATE TABLE equipment_inspections (
  inspection_id           NUMBER(10)    DEFAULT seq_equipment_inspections.NEXTVAL CONSTRAINT nn_insp_inspection_id NOT NULL,
  equipment_id            NUMBER(10)    CONSTRAINT nn_insp_equipment_id NOT NULL,
  inspection_date         DATE          CONSTRAINT nn_insp_inspection_date NOT NULL,
  inspector_code          VARCHAR2(20)  CONSTRAINT nn_insp_inspector_code NOT NULL,
  result_status           VARCHAR2(20)  CONSTRAINT nn_insp_result_status NOT NULL,
  defect_notes            VARCHAR2(500),
  telemetry_temperature_c NUMBER(6,1),
  rotational_speed_rpm    NUMBER(6),
  torque_nm               NUMBER(6,1),
  tool_wear_min           NUMBER(5),
  source_udi              NUMBER(5)
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- 5. SAFETY_INCIDENTS
---------------------------------------------------------------
CREATE TABLE safety_incidents (
  incident_id       NUMBER(10)    DEFAULT seq_safety_incidents.NEXTVAL CONSTRAINT nn_incidents_incident_id NOT NULL,
  mine_id           NUMBER(10)    CONSTRAINT nn_incidents_mine_id NOT NULL,
  equipment_id      NUMBER(10),
  incident_date     DATE          CONSTRAINT nn_incidents_incident_date NOT NULL,
  severity_level    VARCHAR2(15)  CONSTRAINT nn_incidents_severity NOT NULL,
  incident_category VARCHAR2(30)  CONSTRAINT nn_incidents_category NOT NULL,
  injuries_count    NUMBER(4)     DEFAULT 0 CONSTRAINT nn_incidents_injuries NOT NULL,
  description       VARCHAR2(500) CONSTRAINT nn_incidents_description NOT NULL,
  data_source       VARCHAR2(15)  DEFAULT 'SYNTHETIC' CONSTRAINT nn_incidents_data_source NOT NULL
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- 6. GRAFANA_ALERT_LOGS
---------------------------------------------------------------
CREATE TABLE grafana_alert_logs (
  alert_id        NUMBER(10)    DEFAULT seq_grafana_alert_logs.NEXTVAL CONSTRAINT nn_alerts_alert_id NOT NULL,
  equipment_id    NUMBER(10)    CONSTRAINT nn_alerts_equipment_id NOT NULL,
  alert_timestamp TIMESTAMP(6)  DEFAULT CURRENT_TIMESTAMP CONSTRAINT nn_alerts_timestamp NOT NULL,
  alert_level     VARCHAR2(15)  CONSTRAINT nn_alerts_level NOT NULL,
  days_overdue    NUMBER(4)     CONSTRAINT nn_alerts_days_overdue NOT NULL,
  alert_status    VARCHAR2(15)  DEFAULT 'ACTIVE' CONSTRAINT nn_alerts_status NOT NULL
) TABLESPACE minehub_data;

---------------------------------------------------------------
-- Lookup data (3 rows)
---------------------------------------------------------------
INSERT INTO mine_types VALUES ('UNDERGROUND', 'Underground mine (highest risk)',    20);
INSERT INTO mine_types VALUES ('OPEN_PIT',    'Open pit mine (medium risk)',        10);
INSERT INTO mine_types VALUES ('SURFACE',     'Surface mine or quarry (lower risk)', 5);
COMMIT;

SELECT table_name, tablespace_name FROM user_tables ORDER BY table_name;
