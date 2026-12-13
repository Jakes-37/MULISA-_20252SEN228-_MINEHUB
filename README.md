<div align="center">

  <img src="./jj.jpeg" alt="MINEHUB Underground Mining Equipment Banner" width="100%" style="border-radius: 10px;" />

  # MINEHUB
  ### Mining Safety Incidents & Equipment Inspections Tracking System with Grafana Overdue Alerts

  [![Oracle PL/SQL](https://img.shields.io/badge/Database-Oracle%20PL%2FSQL-F80000?style=for-the-badge&logo=oracle&logoColor=white)](https://docs.oracle.com/en/database/oracle/oracle-database/)
  [![Grafana](https://img.shields.io/badge/Monitoring-Grafana%20Alerts-F46800?style=for-the-badge&logo=grafana&logoColor=white)](https://grafana.com/)
  [![Data Source](https://img.shields.io/badge/Dataset-MSHA%20Open%20Data-005A9C?style=for-the-badge)](https://www.msha.gov/data-and-reports)
  [![License](https://img.shields.io/badge/Data%20License-Public%20Domain-2EA44F?style=for-the-badge)](https://catalog.data.gov/dataset/msha-accident-injuries-data-set)

</div>

---

## Student & Course Information

| Field | Details |
| :--- | :--- |
| **Student Name** | MULISA Israel Jakes |
| **Student ID** | `20252SEN228` |
| **Group** | Group B |
| **PDB Name** | `b_20252sen228_jakes_minehub_db` |
| **Project Code** | `MULISA-_20252SEN228-_MINEHUB` |
| **Course Domain** | Mining Site Safety & Database System Architecture |

---

## Problem Statement

Delayed safety inspections and unmonitored equipment wear at active mining sites frequently lead to critical operational failures, preventable workplace incidents, and regulatory non-compliance. Manual inspection logging often results in overlooked maintenance deadlines, exposing mining crews and heavy machinery to severe operational hazards.

---

## Project Objectives

The objective of **MINEHUB** is to design and deploy an automated industrial tracking platform powered by an **Oracle PL/SQL relational database** and **Grafana real-time alerts**:

1. **Centralized Logging:** Maintain a normalized relational schema (3NF) for mine sites, heavy equipment, inspection logs, and incident reports.
2. **Automated Risk Scoring:** Implement a dynamic **Risk-Based Inspection (RBI)** scoring engine in PL/SQL that automatically recalculates equipment risk levels and adjusts inspection frequencies.
3. **Real-Time Monitoring:** Connect Grafana dashboards to dedicated database views to trigger real-time visual alerts (`WARNING` / `CRITICAL`) for overdue equipment inspections.
4. **Regulatory Auditability:** Ensure strict data integrity, automated status overrides, and compliance through database triggers and audit logs.

---

## Data Source

- **Dataset:** MSHA Mine Inspections & Safety Incidents Open Dataset
- **Link:** [Data.gov MSHA Dataset](https://catalog.data.gov/dataset/msha-inspections-dataset)
- **License:** Public Domain
- **Size:** 10,000 rows of equipment maintenance and failure data (loaded in Phase 4).
- **Dataset Card:** For data quality checks and cleaning steps, see [data/dataset_card.md](data/dataset_card.md).

---

## Database Design & Business Process

- **Business Process:** The swimlane diagram for the Heavy Equipment Risk-Based Inspection (RBI) & Overdue Alert Escalation Workflow can be found in [docs/business_process/](docs/business_process/).
- **ERD & Normalization:** The database is normalized to **Third Normal Form (3NF)**. You can view the ERD in the [docs/design/erd.png](docs/design/erd.png) file, and the normalization steps in [docs/design/normalization.md](docs/design/normalization.md).
- **Data Dictionary:** A full list of tables, columns, and constraints is available in [docs/design/data_dictionary.md](docs/design/data_dictionary.md).

---

## System Innovation: Dynamic Risk-Based Inspection (RBI) Engine & Grafana
*(Full documentation and setup are in the `innovation/` folder).*

Rather than relying on static time intervals (e.g., inspecting all machines every 30 days regardless of condition), MINEHUB introduces a **Dynamic Risk-Based Inspection (RBI) Engine** built natively in PL/SQL, combined with a **Grafana Dashboard** for visual monitoring.

- **Dynamic Risk Calculation (`1–100`):** Evaluates each asset based on equipment age, historical incident frequency, operational environment (e.g., underground vs. surface), and inspector notes.
- **Proactive Interval Adjustment:** High-risk machinery automatically receives shortened inspection cycles (e.g., **7 days** instead of **30 days**).
- **Grafana Visualization:** Grafana connects to the `vw_grafana_overdue_alerts` view via a read-only database user, displaying live alarms for machines that have missed their inspection deadlines.

---

## Security & Auditing (Phase VI)

- **Time-Based Rules:** Simple and compound triggers block `INSERT`, `UPDATE`, and `DELETE` operations on weekdays and public holidays (queried from the `holidays` table).
- **Audit Logging:** All denied attempts are written to `dml_audit_log` using an `AUTONOMOUS_TRANSACTION`, guaranteeing the log survives the rollback of the denied action.
- **Access Control:** Users like `mh_inspector` are granted only `EXECUTE` rights on specific procedures (Least Privilege). Direct table manipulation is blocked.
- **SQL Injection Prevention:** All PL/SQL uses strongly typed parameters (`%TYPE`) and bind variables, preventing malicious SQL injection.

---

## Data Pipeline, Challenges, and Future Work

*(Diagram available in [docs/pipeline/data_pipeline.png](docs/pipeline/data_pipeline.png))*

**Pipeline Flow:** 
Raw CSV (Data.gov) → Staging Table → Cleaning/Standardization → 3NF Tables (`equipment`, `inspections`) → PL/SQL RBI Engine → Triggers & Audit Log → Grafana Dashboard.

**Challenges Faced:**
- *Data Quality:* The MSHA dataset had missing temperature values and duplicate UDIs. I solved this by creating a staging table and using `TO_NUMBER(... DEFAULT NULL ON CONVERSION ERROR)` to safely filter out bad rows before loading into production tables.
- *Time-Based Testing:* Testing weekend/holiday triggers on a weekday was difficult. I solved this by temporarily modifying the date-check function to return `'WEEKEND'` and inserting `SYSDATE` into the holidays table for testing.
- *Bulk Performance:* Row-by-row inserts were slow. I resolved this using `BULK COLLECT` and `FORALL` in the package, verified by TKPROF output (1 execute vs. 300 executes).

**Future Work:**
- Automate the MSHA API connection to fetch new incident data daily via `DBMS_SCHEDULER`.
- Add a machine learning module using Oracle Machine Learning (OML) to predict equipment failures based on the temperature and torque metrics.

---

## How to Run This Project

To set up the database from scratch on your own machine:
1. **Create the Database:** Run the scripts in `database/setup/` (01 to 05) to create the PDB, tablespaces, and users.
2. **Build Tables & Load Data:** Run scripts in `plsql/procedures/` and `queries/` folder sequentially. Ensure data from `data/raw/` is imported via SQL Developer's staging wizard.
3. **Compile PL/SQL:** Run the scripts in `plsql/functions/`, `plsql/procedures/`, and finally the `plsql/packages/` body.
4. **Apply Security:** Run the scripts in `plsql/triggers/` to activate the weekday rules and audit logs.
5. **Run Tests:** Execute scripts in the `tests/` folder to verify constraints and business logic.

---

## References & Credible Sources
*   **Research Paper (Scopus/PMC):** *The Future of Mine Safety: A Comprehensive Review of Anti Collision and Inspection Systems in Underground Mines.* PubMed Central. https://pmc.ncbi.nlm.nih.gov/articles/PMC10181612/
*   **Research Paper (ScienceDirect):** *Efficient Risk Based Inspection Framework: Balancing Safety and Budgetary Constraints.* Reliability Engineering & System Safety. https://doi.org/10.1016/j.ress.2024.110519
*   **Report / Statistic (NISR):** *Rwanda Statistical Yearbook 2025 (Mining & Quarrying Sector Performance).* National Institute of Statistics of Rwanda. https://www.statistics.gov.rw/sites/default/files/documents/2025-12/RWANDA_STATISTICAL_YEARBOOK_2025.pdf
*   **Existing System (MSHA):** *Mine Data Retrieval System (MDRS).* U.S. Mine Safety and Health Administration. https://www.msha.gov/data-and-reports
*   **Data Source (Data.gov):** *MSHA Mine Inspections & Safety Incidents Open Dataset.* Data.gov. https://catalog.data.gov/dataset/msha-inspections-dataset
*   **Technical Source (Oracle Docs):** *Oracle Database PL/SQL Language Reference & Grafana Integration.* Oracle Documentation. https://docs.oracle.com/en/database/oracle/oracle-database/
