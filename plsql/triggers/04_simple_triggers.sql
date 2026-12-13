-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 04_simple_triggers.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: four simple (statement-level, BEFORE) triggers. Each checks the weekday/holiday rule once
-- per INSERT, UPDATE or DELETE statement, logs the attempt and blocks forbidden actions.
-- Triggers run with the owner's rights, so employees need no access to the package or the audit table.

CREATE OR REPLACE TRIGGER trg_mines_rule
BEFORE INSERT OR UPDATE OR DELETE ON mines
DECLARE
  v_op VARCHAR2(10);
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_rule_control.enforce_rule('MINES', v_op);
END trg_mines_rule;
/

CREATE OR REPLACE TRIGGER trg_equipment_rule
BEFORE INSERT OR UPDATE OR DELETE ON equipment
DECLARE
  v_op VARCHAR2(10);
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_rule_control.enforce_rule('EQUIPMENT', v_op);
END trg_equipment_rule;
/

CREATE OR REPLACE TRIGGER trg_incidents_rule
BEFORE INSERT OR UPDATE OR DELETE ON safety_incidents
DECLARE
  v_op VARCHAR2(10);
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_rule_control.enforce_rule('SAFETY_INCIDENTS', v_op);
END trg_incidents_rule;
/

CREATE OR REPLACE TRIGGER trg_alerts_rule
BEFORE INSERT OR UPDATE OR DELETE ON grafana_alert_logs
DECLARE
  v_op VARCHAR2(10);
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_rule_control.enforce_rule('GRAFANA_ALERT_LOGS', v_op);
END trg_alerts_rule;
/

SELECT trigger_name, status FROM user_triggers WHERE trigger_name LIKE 'TRG\_%' ESCAPE '\' ORDER BY trigger_name;
SELECT name, text FROM user_errors WHERE type = 'TRIGGER';
