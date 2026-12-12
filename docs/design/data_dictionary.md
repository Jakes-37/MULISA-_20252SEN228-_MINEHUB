# MINEHUB: Data Dictionary and Schema Specification

Author: Mulisa Israel Jakes | Student ID: 20252SEN228 | Group: B | Project: MineHub

This file matches `database/ddl/01_create_tables.sql` and `02_constraints.sql` exactly (Oracle Database 21c XE, pluggable database `b_20252sen228_jakes_minehub_db`, owner `jakes_admin`). If the DDL changes, this file must change too.

## 1. Overview

The schema has **6 tables**, **5 sequences** and **5 views**. Tables are stored in tablespace `MINEHUB_DATA`; primary and unique key indexes are stored in `MINEHUB_IDX`.

### 1.1 Naming conventions

| Object | Convention | Example |
|---|---|---|
| Table | UPPERCASE, plural noun | `EQUIPMENT_INSPECTIONS` |
| Column | lowercase with underscores | `next_inspection_due` |
| Sequence | `seq_<table>` | `seq_mines` |
| NOT NULL | `nn_<table>_<column>` | `nn_mines_mine_code` |
| Primary key | `pk_<table>` | `pk_mines` |
| Unique | `uq_<table>_<column>` | `uq_mines_mine_code` |
| Check | `ck_<table>_<column>` | `ck_mines_status` |
| Foreign key | `fk_<child>_<parent>` | `fk_equipment_mines` |
| View | `vw_<purpose>` | `vw_active_mines` |

No constraint has a system-generated name (`SYS_C...`).

## 2. Table inventory

| Table | Type | Purpose | Rows loaded (Phase IV) |
|---|---|---|---:|
| `MINE_TYPES` | Lookup | Lookup table of mine types and their risk weight (removes the mine_type -> severity factor dependency from MINES, 3NF). | 3 |
| `MINES` | Master | Mining sites. Each mine has one mine type. | 8 (synthetic) |
| `EQUIPMENT` | Master | Machines used at the mines, with their risk score and inspection schedule. | 200 (synthetic, built from the CSV) |
| `EQUIPMENT_INSPECTIONS` | Transaction | One row per inspection of a machine, including the telemetry readings from the source CSV. | 10,000 (real CSV) |
| `SAFETY_INCIDENTS` | Transaction | Safety incidents at a mine, optionally linked to a machine. | 150 (synthetic) |
| `GRAFANA_ALERT_LOGS` | Log | Overdue-inspection alerts shown in Grafana. | 188 at load time (depends on the load date) |

Source data: the real equipment CSV (10,000 rows) feeds `EQUIPMENT_INSPECTIONS`. Mines, machines, incidents and alerts are synthetic (`data_source = 'SYNTHETIC'`).

## 3. Tables and columns

Key legend: PK primary key, FK foreign key, UQ unique, CK check, UQ* part of the composite unique key `(equipment_id, inspection_date)`.

### 3.1 `MINE_TYPES`

Lookup table of mine types and their risk weight (removes the mine_type -> severity factor dependency from MINES, 3NF).

| Column | Data type | Null? | Key | Default | Description |
|---|---|:---:|:---:|---|---|
| `mine_type` | `VARCHAR2(20)` | NOT NULL | PK | - | Mine type code: UNDERGROUND, OPEN_PIT or SURFACE. |
| `type_description` | `VARCHAR2(100)` | NOT NULL | - | - | Plain-language description of the mine type. |
| `env_severity_factor` | `NUMBER(3)` | NOT NULL | CK | - | Risk weight used in RBI scoring (1 to 100). Loaded values: UNDERGROUND 20, OPEN_PIT 10, SURFACE 5. |

Constraints:

| Name | Type | Rule |
|---|---|---|
| `pk_mine_types` | PRIMARY KEY | `mine_type` |
| `ck_mine_types_env_factor` | CHECK | `env_severity_factor BETWEEN 1 AND 100` |

### 3.2 `MINES`

Mining sites. Each mine has one mine type.

| Column | Data type | Null? | Key | Default | Description |
|---|---|:---:|:---:|---|---|
| `mine_id` | `NUMBER(10)` | NOT NULL | PK | `seq_mines.NEXTVAL` | Surrogate primary key. |
| `mine_code` | `VARCHAR2(20)` | NOT NULL | UQ,CK | - | Business code of the mine, must be upper case (e.g. MN-001). |
| `mine_name` | `VARCHAR2(100)` | NOT NULL | - | - | Name of the mine. |
| `location` | `VARCHAR2(100)` | NOT NULL | - | - | Location of the mine. |
| `mine_type` | `VARCHAR2(20)` | NOT NULL | FK | `'SURFACE'` | Type of mine, references MINE_TYPES. |
| `status` | `VARCHAR2(20)` | NOT NULL | CK | `'ACTIVE'` | ACTIVE, SUSPENDED or CLOSED. |

Constraints:

| Name | Type | Rule |
|---|---|---|
| `pk_mines` | PRIMARY KEY | `mine_id` |
| `uq_mines_mine_code` | UNIQUE | `mine_code` |
| `ck_mines_mine_code` | CHECK | `mine_code = UPPER(mine_code)` |
| `ck_mines_status` | CHECK | `status IN ('ACTIVE','SUSPENDED','CLOSED')` |
| `fk_mines_mine_types` | FOREIGN KEY | `mine_type -> MINE_TYPES(mine_type), NO ACTION` |

### 3.3 `EQUIPMENT`

Machines used at the mines, with their risk score and inspection schedule.

| Column | Data type | Null? | Key | Default | Description |
|---|---|:---:|:---:|---|---|
| `equipment_id` | `NUMBER(10)` | NOT NULL | PK | `seq_equipment.NEXTVAL` | Surrogate primary key. |
| `equipment_code` | `VARCHAR2(30)` | NOT NULL | UQ | - | Business code of the machine (e.g. EQ-001). |
| `mine_id` | `NUMBER(10)` | NOT NULL | FK | - | Mine where the machine works, references MINES. |
| `equipment_name` | `VARCHAR2(100)` | NOT NULL | - | - | Name of the machine. |
| `equipment_type` | `VARCHAR2(30)` | NOT NULL | CK | - | HAUL_TRUCK, EXCAVATOR, VENTILATION_FAN, CRUSHER, DRILL_RIG or CONVEYOR_BELT. |
| `model_number` | `VARCHAR2(50)` | NULL | - | - | Manufacturer model, optional. |
| `purchase_date` | `DATE` | NULL | - | - | Date the machine was bought, optional. |
| `baseline_interval_days` | `NUMBER(3)` | NOT NULL | CK | - | Standard days between inspections: 7, 15 or 30. |
| `risk_score` | `NUMBER(3)` | NOT NULL | CK | - | Risk score from 1 to 100 (whole number). |
| `current_status` | `VARCHAR2(25)` | NOT NULL | CK | `'OPERATIONAL'` | OPERATIONAL, INSPECTION_OVERDUE, UNDER_REPAIR or OUT_OF_SERVICE. |
| `last_inspection_date` | `DATE` | NULL | - | - | Date of the latest inspection, NULL if never inspected. |
| `next_inspection_due` | `DATE` | NOT NULL | CK | - | Date the next inspection is due; must not be before last_inspection_date. |

Constraints:

| Name | Type | Rule |
|---|---|---|
| `pk_equipment` | PRIMARY KEY | `equipment_id` |
| `uq_equipment_equipment_code` | UNIQUE | `equipment_code` |
| `ck_equipment_equipment_type` | CHECK | `equipment_type IN ('HAUL_TRUCK','EXCAVATOR','VENTILATION_FAN','CRUSHER','DRILL_RIG','CONVEYOR_BELT')` |
| `ck_equipment_baseline_days` | CHECK | `baseline_interval_days IN (7,15,30)` |
| `ck_equipment_risk_score` | CHECK | `risk_score BETWEEN 1 AND 100` |
| `ck_equipment_current_status` | CHECK | `current_status IN ('OPERATIONAL','INSPECTION_OVERDUE','UNDER_REPAIR','OUT_OF_SERVICE')` |
| `ck_equipment_next_due` | CHECK | `last_inspection_date IS NULL OR next_inspection_due >= last_inspection_date` |
| `fk_equipment_mines` | FOREIGN KEY | `mine_id -> MINES(mine_id), NO ACTION` |

### 3.4 `EQUIPMENT_INSPECTIONS`

One row per inspection of a machine, including the telemetry readings from the source CSV.

| Column | Data type | Null? | Key | Default | Description |
|---|---|:---:|:---:|---|---|
| `inspection_id` | `NUMBER(10)` | NOT NULL | PK | `seq_equipment_inspections.NEXTVAL` | Surrogate primary key. |
| `equipment_id` | `NUMBER(10)` | NOT NULL | FK,UQ* | - | Inspected machine, references EQUIPMENT. |
| `inspection_date` | `DATE` | NOT NULL | UQ* | - | Date of the inspection. Together with equipment_id it is unique (one inspection per machine per day). |
| `inspector_code` | `VARCHAR2(20)` | NOT NULL | - | - | Anonymous inspector badge (no personal name stored). |
| `result_status` | `VARCHAR2(20)` | NOT NULL | CK | - | PASSED, MINOR_DEFECT or CRITICAL_FAIL. |
| `defect_notes` | `VARCHAR2(500)` | NULL | - | - | Free-text notes about the defect, optional. |
| `telemetry_temperature_c` | `NUMBER(6,1)` | NULL | CK | - | Process temperature in degrees Celsius (-50 to 300). |
| `rotational_speed_rpm` | `NUMBER(6)` | NULL | CK | - | Rotational speed in rpm, greater than 0. |
| `torque_nm` | `NUMBER(6,1)` | NULL | CK | - | Torque in Nm, 0 or more. |
| `tool_wear_min` | `NUMBER(5)` | NULL | CK | - | Tool wear in minutes, 0 or more. |
| `source_udi` | `NUMBER(5)` | NULL | UQ | - | UDI of the source CSV row; unique, so a row cannot be loaded twice. |

Constraints:

| Name | Type | Rule |
|---|---|---|
| `pk_equipment_inspections` | PRIMARY KEY | `inspection_id` |
| `uq_equipment_inspections_source_udi` | UNIQUE | `source_udi` |
| `uq_equipment_inspections_equip_date` | UNIQUE | `(equipment_id, inspection_date)` |
| `ck_inspections_result_status` | CHECK | `result_status IN ('PASSED','MINOR_DEFECT','CRITICAL_FAIL')` |
| `ck_inspections_temperature` | CHECK | `telemetry_temperature_c BETWEEN -50 AND 300` |
| `ck_inspections_rpm` | CHECK | `rotational_speed_rpm > 0` |
| `ck_inspections_torque` | CHECK | `torque_nm >= 0` |
| `ck_inspections_tool_wear` | CHECK | `tool_wear_min >= 0` |
| `fk_equipment_inspections_equipment` | FOREIGN KEY | `equipment_id -> EQUIPMENT(equipment_id), ON DELETE CASCADE` |

### 3.5 `SAFETY_INCIDENTS`

Safety incidents at a mine, optionally linked to a machine.

| Column | Data type | Null? | Key | Default | Description |
|---|---|:---:|:---:|---|---|
| `incident_id` | `NUMBER(10)` | NOT NULL | PK | `seq_safety_incidents.NEXTVAL` | Surrogate primary key. |
| `mine_id` | `NUMBER(10)` | NOT NULL | FK | - | Mine where the incident happened, references MINES. |
| `equipment_id` | `NUMBER(10)` | NULL | FK | - | Machine involved, optional; set to NULL if the machine is deleted. |
| `incident_date` | `DATE` | NOT NULL | - | - | Date of the incident. |
| `severity_level` | `VARCHAR2(15)` | NOT NULL | CK | - | LOW, MEDIUM, HIGH or CRITICAL. |
| `incident_category` | `VARCHAR2(30)` | NOT NULL | CK | - | MECHANICAL_FAILURE, ELECTRICAL_HAZARD, STRUCTURAL_DEFECT, OPERATOR_ERROR or OVERHEATING. |
| `injuries_count` | `NUMBER(4)` | NOT NULL | CK | `0` | Number of injuries, 0 or more. |
| `description` | `VARCHAR2(500)` | NOT NULL | - | - | Description of the incident. |
| `data_source` | `VARCHAR2(15)` | NOT NULL | CK | `'SYNTHETIC'` | SYNTHETIC or MSHA (allowed values). All loaded rows are SYNTHETIC. |

Constraints:

| Name | Type | Rule |
|---|---|---|
| `pk_safety_incidents` | PRIMARY KEY | `incident_id` |
| `ck_incidents_severity` | CHECK | `severity_level IN ('LOW','MEDIUM','HIGH','CRITICAL')` |
| `ck_incidents_category` | CHECK | `incident_category IN ('MECHANICAL_FAILURE','ELECTRICAL_HAZARD','STRUCTURAL_DEFECT','OPERATOR_ERROR','OVERHEATING')` |
| `ck_incidents_injuries` | CHECK | `injuries_count >= 0` |
| `ck_incidents_data_source` | CHECK | `data_source IN ('SYNTHETIC','MSHA')` |
| `fk_safety_incidents_mines` | FOREIGN KEY | `mine_id -> MINES(mine_id), NO ACTION` |
| `fk_safety_incidents_equipment` | FOREIGN KEY | `equipment_id -> EQUIPMENT(equipment_id), ON DELETE SET NULL` |

### 3.6 `GRAFANA_ALERT_LOGS`

Overdue-inspection alerts shown in Grafana.

| Column | Data type | Null? | Key | Default | Description |
|---|---|:---:|:---:|---|---|
| `alert_id` | `NUMBER(10)` | NOT NULL | PK | `seq_grafana_alert_logs.NEXTVAL` | Surrogate primary key. |
| `equipment_id` | `NUMBER(10)` | NOT NULL | FK | - | Overdue machine, references EQUIPMENT. |
| `alert_timestamp` | `TIMESTAMP(6)` | NOT NULL | - | `CURRENT_TIMESTAMP` | When the alert was raised. |
| `alert_level` | `VARCHAR2(15)` | NOT NULL | CK | - | WARNING (1 to 14 days overdue) or CRITICAL (over 14 days). |
| `days_overdue` | `NUMBER(4)` | NOT NULL | - | - | Days overdue when the alert was raised (snapshot). |
| `alert_status` | `VARCHAR2(15)` | NOT NULL | CK | `'ACTIVE'` | ACTIVE, ACKNOWLEDGED or RESOLVED. |

Constraints:

| Name | Type | Rule |
|---|---|---|
| `pk_grafana_alert_logs` | PRIMARY KEY | `alert_id` |
| `ck_alerts_level` | CHECK | `alert_level IN ('WARNING','CRITICAL')` |
| `ck_alerts_status` | CHECK | `alert_status IN ('ACTIVE','ACKNOWLEDGED','RESOLVED')` |
| `ck_alerts_level_days` | CHECK | `(alert_level='WARNING' AND days_overdue BETWEEN 1 AND 14) OR (alert_level='CRITICAL' AND days_overdue > 14)` |
| `fk_grafana_alert_logs_equipment` | FOREIGN KEY | `equipment_id -> EQUIPMENT(equipment_id), ON DELETE CASCADE` |

## 4. Relationships and delete rules

Oracle has no `RESTRICT` keyword and no `ON UPDATE CASCADE`. The default rule is **NO ACTION**: Oracle rejects a delete (ORA-02292) or a key change while child rows exist.

| Parent | Child | FK column | Cardinality | Delete rule | Meaning |
|---|---|---|:---:|---|---|
| `MINE_TYPES` | `MINES` | `mine_type` | 1 : N | NO ACTION | A mine type in use cannot be deleted. |
| `MINES` | `EQUIPMENT` | `mine_id` | 1 : N | NO ACTION | A mine that still has machines cannot be deleted. |
| `MINES` | `SAFETY_INCIDENTS` | `mine_id` | 1 : N | NO ACTION | A mine with incident history cannot be deleted. |
| `EQUIPMENT` | `EQUIPMENT_INSPECTIONS` | `equipment_id` | 1 : N | ON DELETE CASCADE | Deleting a machine deletes its inspections. |
| `EQUIPMENT` | `GRAFANA_ALERT_LOGS` | `equipment_id` | 1 : N | ON DELETE CASCADE | Deleting a machine deletes its alerts. |
| `EQUIPMENT` | `SAFETY_INCIDENTS` | `equipment_id` | 0..1 : N | ON DELETE SET NULL | Deleting a machine keeps its incidents; `equipment_id` becomes NULL. |

Updating a parent key that has children (for example `UPDATE mines SET mine_id = 99999`) fails with ORA-02292 because no `ON UPDATE CASCADE` exists. Surrogate keys are never changed, so this is acceptable.

## 5. Sequences

All five sequences use `START WITH 1 INCREMENT BY 1 NOCACHE` and are used as column defaults (`DEFAULT seq_x.NEXTVAL`): `seq_mines`, `seq_equipment`, `seq_equipment_inspections`, `seq_safety_incidents`, `seq_grafana_alert_logs`. `MINE_TYPES` has no sequence because its key is the natural code `mine_type`.

## 6. Views

| View | Purpose | Protection |
|---|---|---|
| `VW_EQUIPMENT_OVERVIEW` | Machine details joined with mine information | - |
| `VW_INCIDENT_SUMMARY_BY_MINE` | Incidents summarised per mine (GROUP BY) | - |
| `VW_INSPECTION_SUMMARY_BY_TYPE` | Inspection results summarised per equipment type (GROUP BY) | - |
| `VW_GRAFANA_OVERDUE_ALERTS` | Source for the Grafana dashboard; the dashboard only reads, so changes are blocked | `WITH READ ONLY` |
| `VW_ACTIVE_MINES` | Only mines with `status = 'ACTIVE'`; an update that would move a row out of the view is rejected (ORA-01402) | `WITH CHECK OPTION` |

## 7. Design decisions

- `alert_level` is stored although it can be derived from `days_overdue`. It is a snapshot taken when the alert was raised, and `ck_alerts_level_days` stops the two from disagreeing.
- `risk_score` is stored for fast dashboards and is a whole number from 1 to 100.
- `inspector_code` is an anonymous badge. No inspector name is stored (privacy), so no inspector table is needed.
- `SAFETY_INCIDENTS` keeps `mine_id` and an optional `equipment_id`, because an incident must keep its site even if the machine is removed.
- `source_udi` links each inspection to its CSV row and is unique, so the load cannot create duplicates.
- The 10,000 CSV rows contain 27 rows where `target` disagrees with `failure_type` (9 `No Failure` with target 1, 18 `Random Failures` with target 0). They were kept unchanged.

## 8. Phase V and VI objects

PL/SQL objects (package `pkg_minehub`, functions, procedures, triggers, `HOLIDAYS`, audit tables, roles) are added in Phases V and VI. They are documented in `plsql/README.md` and `docs/phase6_report.pdf`, and are not repeated here.
