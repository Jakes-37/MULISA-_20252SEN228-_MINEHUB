# MINEHUB Phase V: PL/SQL Development

Author: Mulisa Israel Jakes | Student ID: 20252SEN228 | Group: B | Project: MineHub
Database: Oracle 21c XE, PDB `b_20252sen228_jakes_minehub_db`, owner `jakes_admin`.

## Run order
| Step | Script | Object |
|---|---|---|
| 1 | `packages/01_pkg_minehub_spec.sql` | package specification (constants and public subprograms) |
| 2-5 | `functions/02` to `05` | `fn_get_env_factor`, `fn_interval_for_score`, `fn_calculate_rbi_score`, `fn_is_inspection_date_valid` |
| 6-9 | `procedures/06` to `09` | `sp_record_inspection`, `sp_set_equipment_status`, `sp_register_incident`, `sp_process_overdue_inspections` |
| 10 | `packages/10_pkg_minehub_body.sql` | package body |
| 11 | `packages/11_grants.sql` | least-privilege grants |
| 12 | `analytics/12_window_functions.sql` | 5 window-function analyses |
| Tests | `tests/phase5_compile_check.sql`, `tests/phase5_tests.sql` | compile proof and tests |

## What the system must do (requirement questions)
**Procedures (which tasks change data, which parameters?)**
| Procedure | Task | IN | OUT | IN OUT |
|---|---|---|---|---|
| `sp_record_inspection` | record an inspection and update the machine (dates, risk, status) | machine, inspector, result, date, notes | inspection id | - |
| `sp_set_equipment_status` | change a machine's status; an overdue machine cannot become OPERATIONAL | machine | - | status (requested in, applied out) |
| `sp_register_incident` | record an incident; recalculate risk; force re-inspection for HIGH/CRITICAL | mine, machine, severity, category, injuries, description | incident id | - |
| `sp_process_overdue_inspections` | flag overdue machines and create alerts | - | machines flagged, alerts created | - |

**Functions (what is calculated, validated, looked up, and where is it called?)**
| Function | Type | Called from |
|---|---|---|
| `fn_get_env_factor` | lookup (mine type risk weight) | `fn_calculate_rbi_score` |
| `fn_interval_for_score` | calculation (score to 7/15/30 days) | `sp_record_inspection`, `sp_register_incident`, `pkg_minehub.refresh_all_risk_scores` |
| `fn_calculate_rbi_score` | calculation (risk score 1 to 100) | the same three, and SQL queries |
| `fn_is_inspection_date_valid` | validation | `sp_record_inspection` |

**Package `pkg_minehub`.** Public: the business constants, `refresh_all_risk_scores`, `run_daily_job`, `count_overdue`. Private (only in the body, hidden from other users): `valid_batch_size` and `log_message`. The standalone procedures and functions stay outside the package so each can be granted separately (employees get 3 procedures, only the administrator gets the package).

**Explicit cursor.** `refresh_all_risk_scores` must handle every machine. It opens `cur_equipment`, fetches with `BULK COLLECT ... LIMIT`, calculates scores in memory, and writes them back with one `FORALL UPDATE` per batch. Bulk processing is faster than row by row once there are many rows, because the SQL engine is called once per batch and not once per row (fewer context switches). With 200 machines the gain is small; with thousands of machines it is large.

**Window functions** are in `analytics/12_window_functions.sql`: RANK (risk per mine), LAG (temperature change), running SUM (injuries over time), LAG on dates (inspection gaps against the baseline interval), NTILE (risk quartiles). Each query states its business question and decision.

**Transactions.** Operations that must succeed or fail together: inspection insert plus machine update; incident insert plus machine update; the flag-and-alert steps of the daily job.

## Design questions
**1. Which business problem does each subprogram solve, and why in the database?**
`sp_record_inspection` keeps the inspection history and the machine's schedule consistent. `sp_set_equipment_status` enforces that an overdue machine cannot be marked OPERATIONAL. `sp_register_incident` links an incident to risk and re-inspection. `sp_process_overdue_inspections` feeds the Grafana alerts. `fn_calculate_rbi_score` and `fn_interval_for_score` give one single definition of risk and interval. These rules live in the database because several programs (the app, Grafana, batch jobs, SQL scripts) use the same data. One copy of the rule cannot be bypassed or implemented differently in each program, and the data does not travel to the application and back.

**2. How does the code keep working if a column's type or size changes?**
Every variable and parameter that holds a column value is declared with `%TYPE` (for example `equipment.risk_score%TYPE`), so it follows the column. Package constants also use `%TYPE`. No code lists columns with `SELECT *` or inserts without a column list.

**3. Which values might change, and how are they kept out of the code?**
The risk thresholds (70, 40), intervals (7, 15, 30), alert limit (14 days), history window (12 months), point values and the status, result and severity names are constants in the package specification, so a rule changes in one place. The mine risk weights come from the table `MINE_TYPES`, not from code. The batch limit is a parameter.

**4. Which Oracle errors can each subprogram raise, and what does the user see?**
| Subprogram | Errors handled | Message the user sees |
|---|---|---|
| `fn_get_env_factor` | NO_DATA_FOUND | ORA-20111 equipment not found |
| `fn_interval_for_score` | user exception (score NULL or outside 1 to 100) | ORA-20121 score must be between 1 and 100 |
| `fn_calculate_rbi_score` | NO_DATA_FOUND | ORA-20131 equipment not found |
| `fn_is_inspection_date_valid` | NO_DATA_FOUND returns 'N'; others | ORA-20141 unexpected error |
| `sp_record_inspection` | invalid input, NO_DATA_FOUND, ORA-02290, DUP_VAL_ON_INDEX | ORA-20101 invalid input, 20102 machine not found, 20103 value not allowed, 20104 duplicate inspection, 20109 unexpected |
| `sp_set_equipment_status` | NULL status, NO_DATA_FOUND, ORA-02290 | ORA-20201, 20202, 20203, 20209 |
| `sp_register_incident` | mine mismatch, NO_DATA_FOUND, ORA-02291, ORA-02290 | ORA-20302 machine not in that mine, 20303 machine not found, 20301 mine not found, 20304 value not allowed, 20309 unexpected |
| `sp_process_overdue_inspections` | any error | ORA-20401 (both steps undone) |
| `pkg_minehub` | invalid batch size, any error, unknown mine | ORA-20501, 20502, 20503, 20511, 20519 |
Each handler rolls back to the subprogram's savepoint, then raises a clear message with `RAISE_APPLICATION_ERROR`. Errors already in the 20000 to 20999 range are passed on unchanged, so the original message is not lost. Phase VI uses the range 20900 and above, so there is no clash.

**5. Where should each COMMIT happen?**
Not inside `sp_record_inspection`, `sp_set_equipment_status`, `sp_register_incident` and `sp_process_overdue_inspections`: they are parts of a larger unit of work, so the caller decides whether to COMMIT or ROLLBACK (for example, record an inspection and a status change together). The only COMMIT is in `pkg_minehub.run_daily_job`, the top-level entry point called by the scheduler, so the whole job commits as one unit.

**6. What does each window-function result tell the business?**
A1 (RANK): the three riskiest machines per mine, so inspectors visit them first. A2 (LAG): machines whose temperature rose since the last inspection, for early checks. A3 (running SUM): cumulative injuries per mine, for deciding when to order a safety review. A4 (LAG on dates): machines inspected less often than their baseline interval, for adding inspector capacity. A5 (NTILE): how the fleet divides into four risk groups, for planning budget and hours.

**7. How is it proved that every object compiled?**
`tests/phase5_compile_check.sql` lists all objects with their status (every row VALID), and the queries on `user_errors` and on invalid objects return no rows. Each script ends with the same check for its own object. Screenshot: `screenshots/phase5_compile_check.png`.

**8. Naming convention and why it matters**
| Item | Convention | Example |
|---|---|---|
| Procedure | `sp_` + verb phrase | `sp_record_inspection` |
| Function | `fn_` + what it returns | `fn_calculate_rbi_score` |
| Package | `pkg_` + domain | `pkg_minehub` |
| Parameter | `p_` | `p_equipment_id` |
| Local variable | `v_` | `v_score` |
| Constant | `c_` | `c_high_risk_min` |
| Cursor | `cur_` | `cur_equipment` |
| Collection type / variable | `t_` | `t_ids` |
| User exception | `e_` | `e_invalid_input` |
| Savepoint | `sp_<name>_start` | `sp_record_inspection_start` |
A fixed prefix tells the reader what kind of name it is, avoids clashes between parameters and column names inside SQL, and makes the code easier to search and review.

## Testing questions
`tests/phase5_tests.sql` runs 56 checks. Every line prints PASS or FAIL with the expected and the actual value. Test codes: N = normal input, E = edge case on a business-rule boundary, I = invalid input.
1. Normal inputs that must succeed: tests marked N (for example P1-N, P2-N, K1-N).
2. Edge cases on the boundaries: scores 1, 39, 40, 69, 70, 100 (F2-E), a date of tomorrow (F4-E), a critical failure (P1-E), the maximum batch size 1000 (K1-E), an overdue machine requested as OPERATIONAL (P3-E).
3. Invalid inputs that must be rejected: tests marked I, each with the Oracle error it must raise.
4. Recording: the Script Output is saved as `tests/phase5_test_results.txt` and a screenshot shows the expected and actual columns.
5. A transaction that fails part-way (test T1): two inspections in one unit; the second fails, the caller does `ROLLBACK TO SAVEPOINT`, and the inspection count and the last inspection date are exactly as before. Every test run ends with `ROLLBACK`.

## Link with Phase VI
The procedures run with their owner's rights, but the weekday and holiday triggers check the login user (`SESSION_USER`). An employee who calls `sp_record_inspection` on a weekday is still denied, and the attempt is logged.
