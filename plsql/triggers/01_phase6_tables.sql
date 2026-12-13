-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 01_phase6_tables.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: Phase VI tables: HOLIDAYS, DML_AUDIT_LOG, RULE_SETTINGS (test date), RULE_EXEMPT_USERS.
-- Run once. To start over, run the reset lines at the bottom of this file.

CREATE SEQUENCE seq_holidays      START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_dml_audit_log START WITH 1 INCREMENT BY 1 NOCACHE;

---------------------------------------------------------------
-- HOLIDAYS: public holiday dates (Rwanda)
---------------------------------------------------------------
CREATE TABLE holidays (
  holiday_id   NUMBER(10)    DEFAULT seq_holidays.NEXTVAL CONSTRAINT nn_holidays_holiday_id NOT NULL,
  holiday_date DATE          CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name VARCHAR2(100) CONSTRAINT nn_holidays_holiday_name NOT NULL,
  note_text    VARCHAR2(200)
) TABLESPACE minehub_data;
ALTER TABLE holidays ADD CONSTRAINT pk_holidays PRIMARY KEY (holiday_id) USING INDEX TABLESPACE minehub_idx;
ALTER TABLE holidays ADD CONSTRAINT uq_holidays_holiday_date UNIQUE (holiday_date) USING INDEX TABLESPACE minehub_idx;
ALTER TABLE holidays ADD CONSTRAINT ck_holidays_holiday_date CHECK (holiday_date = TRUNC(holiday_date));

---------------------------------------------------------------
-- DML_AUDIT_LOG: one row per attempt (ALLOWED or DENIED)
---------------------------------------------------------------
CREATE TABLE dml_audit_log (
  audit_id      NUMBER(12)    DEFAULT seq_dml_audit_log.NEXTVAL CONSTRAINT nn_audit_audit_id NOT NULL,
  db_user       VARCHAR2(128) CONSTRAINT nn_audit_db_user NOT NULL,
  action_time   TIMESTAMP(6)  DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_action_time NOT NULL,
  table_name    VARCHAR2(30)  CONSTRAINT nn_audit_table_name NOT NULL,
  operation     VARCHAR2(10)  CONSTRAINT nn_audit_operation NOT NULL,
  result        VARCHAR2(10)  CONSTRAINT nn_audit_result NOT NULL,
  rows_affected NUMBER(10),
  reason        VARCHAR2(200),
  client_host   VARCHAR2(100)
) TABLESPACE minehub_data;
ALTER TABLE dml_audit_log ADD CONSTRAINT pk_dml_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE minehub_idx;
ALTER TABLE dml_audit_log ADD CONSTRAINT ck_audit_operation CHECK (operation IN ('INSERT','UPDATE','DELETE'));
ALTER TABLE dml_audit_log ADD CONSTRAINT ck_audit_result CHECK (result IN ('ALLOWED','DENIED'));

---------------------------------------------------------------
-- RULE_SETTINGS: holds the optional TEST_DATE used to test weekend and holiday behaviour
---------------------------------------------------------------
CREATE TABLE rule_settings (
  setting_name VARCHAR2(30) CONSTRAINT nn_rule_settings_name NOT NULL,
  setting_date DATE
) TABLESPACE minehub_data;
ALTER TABLE rule_settings ADD CONSTRAINT pk_rule_settings PRIMARY KEY (setting_name) USING INDEX TABLESPACE minehub_idx;

---------------------------------------------------------------
-- RULE_EXEMPT_USERS: accounts the weekday/holiday rule does not apply to
---------------------------------------------------------------
CREATE TABLE rule_exempt_users (
  username  VARCHAR2(128) CONSTRAINT nn_exempt_username NOT NULL,
  note_text VARCHAR2(100)
) TABLESPACE minehub_data;
ALTER TABLE rule_exempt_users ADD CONSTRAINT pk_rule_exempt_users PRIMARY KEY (username) USING INDEX TABLESPACE minehub_idx;
INSERT INTO rule_exempt_users VALUES ('JAKES_ADMIN', 'Schema owner: maintenance, data loads and the daily batch job');

---------------------------------------------------------------
-- Holiday data (Rwanda). Fixed-date holidays and Easter-based dates.
-- Eid dates depend on moon sighting: add them when the government announces them.
-- Confirm every date at https://www.gov.rw/holidays before the final submission.
---------------------------------------------------------------
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2026-12-25', 'Christmas Day', NULL);
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2026-12-26', 'Boxing Day', 'Falls on a Saturday');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2026-12-28', 'Boxing Day holiday (compensation)', 'Monday after the weekend Boxing Day');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-01-01', 'New Year''s Day', NULL);
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-01-02', 'New Year holiday', 'Second New Year day');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-02-01', 'Heroes'' Day', NULL);
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-03-26', 'Good Friday', 'Easter-based date');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-03-29', 'Easter Monday', 'Easter-based date');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-04-07', 'Genocide against the Tutsi Memorial Day', NULL);
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-05-01', 'Labour Day', 'Falls on a Saturday');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-07-01', 'Independence Day', NULL);
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-07-04', 'Liberation Day', 'Falls on a Sunday');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-08-06', 'Umuganura (Harvest Day)', 'First Friday of August');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-12-25', 'Christmas Day', 'Falls on a Saturday');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-12-26', 'Boxing Day', 'Falls on a Sunday');
INSERT INTO holidays (holiday_date, holiday_name, note_text) VALUES (DATE '2027-12-27', 'Christmas holiday (compensation)', 'Monday after the weekend');
COMMIT;

---------------------------------------------------------------
-- Holidays of the upcoming month window: today to the end of next month
---------------------------------------------------------------
CREATE OR REPLACE VIEW vw_upcoming_holidays AS
SELECT holiday_date, holiday_name
FROM holidays
WHERE holiday_date BETWEEN TRUNC(SYSDATE) AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE), 1))
WITH READ ONLY;

SELECT * FROM holidays ORDER BY holiday_date;
SELECT * FROM vw_upcoming_holidays ORDER BY holiday_date;

-- RESET (only if you must start over; run these lines by hand):
-- DROP VIEW vw_upcoming_holidays;
-- DROP TABLE holidays PURGE; DROP TABLE dml_audit_log PURGE;
-- DROP TABLE rule_settings PURGE; DROP TABLE rule_exempt_users PURGE;
-- DROP SEQUENCE seq_holidays; DROP SEQUENCE seq_dml_audit_log;
