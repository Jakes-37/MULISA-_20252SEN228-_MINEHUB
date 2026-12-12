# MINEHUB: Normalization Analysis (UNF to 3NF / BCNF)

Author: Mulisa Israel Jakes | Student ID: 20252SEN228 | Group: B | Project: MineHub

This document matches `database/ddl/01_create_tables.sql`, `02_constraints.sql` and `docs/design/data_dictionary.md`: **6 tables** (`MINE_TYPES`, `MINES`, `EQUIPMENT`, `EQUIPMENT_INSPECTIONS`, `SAFETY_INCIDENTS`, `GRAFANA_ALERT_LOGS`).

---

## 1. Context and goals

- **System:** MINEHUB, Mining Site Operations and Equipment Safety Tracking System (Oracle).
- **Goals of normalization:**
  1. Remove duplicated data (mine details and machine details repeated in every log row).
  2. Prevent insertion, update and deletion anomalies.
  3. Allow clean primary key and foreign key constraints.
  4. Keep each fact in one place so queries and PL/SQL stay simple.

---

## 2. Unnormalized form (UNF) and anomalies

Field spreadsheets often arrive as one flat log:

```
UNNORMALIZED_MINING_SAFETY_LOG(
  mine_code, mine_name, mine_location, mine_type, env_factor,
  equipment_code, equipment_name, equipment_type, purchase_date,
  baseline_interval, risk_score, current_status, next_inspection_due,
  inspector_code, inspection_date, result_status, defect_notes,
  telemetry_temp, rotational_speed, torque, tool_wear, source_udi,
  incident_id, incident_category, severity_level, injuries,
  alert_id, alert_level, alert_timestamp
)
```

| Anomaly | Example | Problem |
|---|---|---|
| Insertion | A new mine `MN-009` has no machines yet. | It cannot be stored without a fake `equipment_code` or `inspection_date`. |
| Update | The risk weight of an open pit mine changes from 10 to 12. | The value is repeated in thousands of rows. Missing one row leaves the same type with two weights. |
| Deletion | Old haul truck `EQ-901` and its logs are deleted. | The only record of its mine may disappear too. |

---

## 3. First Normal Form (1NF)

**Rules:** every value is atomic, every column has one domain, every row is unique (has a key).

**Steps:**
- Lists in one cell (several defects or several incidents) are split into separate rows.
- A key is chosen for the flat log.

```
MINING_LOG_1NF key = { equipment_code, inspection_date, incident_id, alert_id }
```

> Note: this flat log joins four independent events (inspection, incident, alert, machine). The combined key is only a teaching device to show the dependencies. In the final design each event gets its own table and its own simple key.

**Functional dependencies (FDs) found:**

| FD | Dependency |
|---|---|
| FD1 | `mine_code` -> `mine_name`, `mine_location`, `mine_type` |
| FD2 | `mine_type` -> `env_factor` (the risk weight is decided by the kind of mine) |
| FD3 | `equipment_code` -> `equipment_name`, `equipment_type`, `purchase_date`, `baseline_interval`, `risk_score`, `current_status`, `next_inspection_due`, `mine_code` |
| FD4 | `equipment_code`, `inspection_date` -> `inspector_code`, `result_status`, `defect_notes`, telemetry values, `source_udi` |
| FD5 | `incident_id` -> `incident_category`, `severity_level`, `injuries`, `equipment_code`, `mine_code` |
| FD6 | `alert_id` -> `alert_level`, `alert_timestamp`, `equipment_code` |

---

## 4. Second Normal Form (2NF)

**Rule:** 1NF and no partial dependency (no non-key attribute depends on only part of a composite key).

**Partial dependencies found:**
- Machine attributes depend only on `equipment_code`.
- Incident attributes depend only on `incident_id`.
- Alert attributes depend only on `alert_id`.

**Decomposition:**

```
EQUIPMENT_2NF(PK equipment_code, equipment_name, equipment_type, purchase_date,
              baseline_interval, risk_score, current_status, next_inspection_due,
              mine_code, mine_name, mine_location, mine_type, env_factor)
INSPECTION_2NF(PK equipment_code + inspection_date, inspector_code,
              result_status, defect_notes, telemetry values, source_udi)
INCIDENT_2NF(PK incident_id, equipment_code, mine_code, incident_category,
              severity_level, injuries)
ALERT_2NF(PK alert_id, equipment_code, alert_level, alert_timestamp)
```

---

## 5. Third Normal Form (3NF)

**Rule:** 2NF and no transitive dependency (no non-key attribute depends on another non-key attribute).

**Transitive dependencies found in `EQUIPMENT_2NF`:**

```
equipment_code -> mine_code -> mine_name, mine_location, mine_type
mine_type -> env_factor
so  equipment_code -> mine_name, mine_location, mine_type, env_factor  (transitive)
```

**Fix (two steps):**
1. Move the mine facts into `MINES`. `EQUIPMENT` keeps only the foreign key `mine_id`.
2. Move the risk weight into a lookup table `MINE_TYPES`, because `env_factor` depends on `mine_type`, not on the mine itself. `MINES` keeps only the foreign key `mine_type`.

**Transitive dependency in `INSPECTION_2NF`:** `inspector_code` -> `inspector_name`.
Decision: the final design stores only the **anonymous inspector badge** (`inspector_code`), with no inspector name (this also protects privacy). Without `inspector_name` the dependency no longer exists, so no inspector table is needed.

### Final 3NF schema (6 tables)

```
MINE_TYPES(PK mine_type, type_description, env_severity_factor)
MINES(PK mine_id, UQ mine_code, mine_name, location, FK mine_type, status)
EQUIPMENT(PK equipment_id, UQ equipment_code, FK mine_id, equipment_name, equipment_type,
          model_number, purchase_date, baseline_interval_days, risk_score,
          current_status, last_inspection_date, next_inspection_due)
EQUIPMENT_INSPECTIONS(PK inspection_id, FK equipment_id, inspection_date, inspector_code,
          result_status, defect_notes, telemetry_temperature_c, rotational_speed_rpm,
          torque_nm, tool_wear_min, UQ source_udi, UQ (equipment_id, inspection_date))
SAFETY_INCIDENTS(PK incident_id, FK mine_id, FK equipment_id (nullable), incident_date,
          severity_level, incident_category, injuries_count, description, data_source)
GRAFANA_ALERT_LOGS(PK alert_id, FK equipment_id, alert_timestamp, alert_level,
          days_overdue, alert_status)
```

| Table | Functional dependencies |
|---|---|
| MINE_TYPES | `mine_type` -> `type_description`, `env_severity_factor` |
| MINES | `mine_id` -> all columns; `mine_code` -> all columns (candidate key) |
| EQUIPMENT | `equipment_id` -> all columns; `equipment_code` -> all columns (candidate key) |
| EQUIPMENT_INSPECTIONS | `inspection_id` -> all columns; `(equipment_id, inspection_date)` -> all columns (candidate key); `source_udi` -> all columns (candidate key) |
| SAFETY_INCIDENTS | `incident_id` -> all columns |
| GRAFANA_ALERT_LOGS | `alert_id` -> all columns |

---

## 6. BCNF and 4NF

**BCNF rule:** for every non-trivial FD X -> Y, X must be a superkey.

| Table | Determinants | Result |
|---|---|---|
| MINE_TYPES | `mine_type` (PK) | BCNF |
| MINES | `mine_id` and `mine_code`, both candidate keys | BCNF |
| EQUIPMENT | `equipment_id` and `equipment_code`, both candidate keys | BCNF |
| EQUIPMENT_INSPECTIONS | `inspection_id`, `(equipment_id, inspection_date)` and `source_udi`, all candidate keys | BCNF |
| SAFETY_INCIDENTS | `incident_id` | BCNF |
| GRAFANA_ALERT_LOGS | `alert_id` | BCNF |

All 6 tables are in BCNF. Moving `env_severity_factor` to `MINE_TYPES` is what makes `MINES` satisfy BCNF.

**4NF:** no table stores two independent multi-valued facts about the same key, so there is no multi-valued dependency. The schema is in 4NF.

---

## 7. Design decisions that need an explanation

| Decision | Reason |
|---|---|
| `alert_level` is stored although it can be worked out from `days_overdue` (1 to 14 = WARNING, over 14 = CRITICAL) | It is a **snapshot**: the level at the time the alert was raised, even if the rules change later. The check `ck_alerts_level_days` stops it from disagreeing with `days_overdue`. |
| `risk_score` is stored although it is calculated by PL/SQL | Stored for fast dashboards. Only the PL/SQL risk function and procedures write it (Phase V). |
| `SAFETY_INCIDENTS` stores `mine_id` and also `equipment_id` | The machine is optional, and a machine can move to another mine later. The incident must keep the site where it happened. |
| Surrogate keys on the main tables | Business codes (`mine_code`, `equipment_code`) can change; they stay protected by UNIQUE constraints. |
| `source_udi` is unique | It links each inspection to its CSV row, so a row cannot be loaded twice. |

---

## 8. Mapping from UNF to the final tables

| UNF attribute | Final table | Role |
|---|---|---|
| `mine_code` | MINES | Alternate key (UNIQUE), upper case CHECK |
| `mine_name`, `mine_location` | MINES | Non-key (`mine_name`, `location`) |
| `mine_type` | MINES | Foreign key to `MINE_TYPES` |
| `env_factor` | MINE_TYPES | Non-key (`env_severity_factor`), CHECK 1 to 100 |
| `equipment_code` | EQUIPMENT | Alternate key (UNIQUE) |
| `equipment_name`, `purchase_date` | EQUIPMENT | Non-key |
| `equipment_type` | EQUIPMENT | CHECK (6 values) |
| `baseline_interval` | EQUIPMENT | `baseline_interval_days`, CHECK (7, 15, 30) |
| `risk_score` | EQUIPMENT | CHECK 1 to 100, computed by PL/SQL |
| `current_status` | EQUIPMENT | CHECK (OPERATIONAL, INSPECTION_OVERDUE, UNDER_REPAIR, OUT_OF_SERVICE) |
| `next_inspection_due` | EQUIPMENT | CHECK not before last inspection; used by `VW_GRAFANA_OVERDUE_ALERTS` |
| `inspector_code` | EQUIPMENT_INSPECTIONS | Non-key (anonymous badge); **not** part of any unique key |
| `inspection_date` | EQUIPMENT_INSPECTIONS | Non-key; unique together with `equipment_id` |
| `result_status` | EQUIPMENT_INSPECTIONS | CHECK (PASSED, MINOR_DEFECT, CRITICAL_FAIL) |
| `defect_notes` | EQUIPMENT_INSPECTIONS | Non-key, optional |
| `telemetry_temp` | EQUIPMENT_INSPECTIONS | `telemetry_temperature_c`, CHECK -50 to 300 |
| `rotational_speed`, `torque`, `tool_wear` | EQUIPMENT_INSPECTIONS | `rotational_speed_rpm` (> 0), `torque_nm` (>= 0), `tool_wear_min` (>= 0) |
| `source_udi` | EQUIPMENT_INSPECTIONS | Alternate key (UNIQUE) |
| `incident_id` | SAFETY_INCIDENTS | Primary key |
| `severity_level` | SAFETY_INCIDENTS | CHECK (LOW, MEDIUM, HIGH, CRITICAL) |
| `alert_id` | GRAFANA_ALERT_LOGS | Primary key |
| `alert_level` | GRAFANA_ALERT_LOGS | CHECK (WARNING, CRITICAL) plus consistency check with `days_overdue` |

---

## 9. Lossless join and dependency preservation

**Lossless join.** Splitting R into R1 and R2 is lossless if the common attributes determine R1 or R2.

| Split | Common attribute | Why lossless |
|---|---|---|
| EQUIPMENT and MINES | `mine_id` | `mine_id` is the primary key of MINES. |
| MINES and MINE_TYPES | `mine_type` | `mine_type` is the primary key of MINE_TYPES. |
| EQUIPMENT_INSPECTIONS and EQUIPMENT | `equipment_id` | `equipment_id` is the primary key of EQUIPMENT. |

Joining the tables gives back the original rows with no extra (spurious) rows.

**Dependency preservation.** Each FD can be checked inside a single table:

- FD1 is kept in `MINES`; FD2 is kept in `MINE_TYPES`.
- FD3 is kept in `EQUIPMENT`.
- FD4 is kept in `EQUIPMENT_INSPECTIONS`.
- FD5 is kept in `SAFETY_INCIDENTS`; FD6 is kept in `GRAFANA_ALERT_LOGS`.
- The only dependency not kept is `inspector_code` -> `inspector_name`, because the inspector name is intentionally not stored (privacy).

So the decomposition preserves every dependency that is still part of the design.
