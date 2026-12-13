-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 05_compound_trigger_inspections.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: one COMPOUND trigger on EQUIPMENT_INSPECTIONS (the largest table, loaded 10,000 rows at a time).
--   BEFORE STATEMENT : check the rule once and block forbidden actions (denied attempt is logged).
--   AFTER EACH ROW   : only counts the rows (no table access, so no mutating-table error).
--   AFTER STATEMENT  : writes ONE audit row with the number of rows changed.
-- Why compound: a row-level simple trigger would write one audit row per row (10,000 for a bulk load)
-- and a statement-level simple trigger cannot know how many rows the statement changed.
-- The compound trigger keeps the statement state (operation, row counter) in one place.

CREATE OR REPLACE TRIGGER trg_inspections_compound
FOR INSERT OR UPDATE OR DELETE ON equipment_inspections
COMPOUND TRIGGER

  g_op   VARCHAR2(10);
  g_rows PLS_INTEGER := 0;

  BEFORE STATEMENT IS
  BEGIN
    g_op   := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    g_rows := 0;
    pkg_rule_control.enforce_rule('EQUIPMENT_INSPECTIONS', g_op, FALSE);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_rows := g_rows + 1;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    pkg_rule_control.log_allowed('EQUIPMENT_INSPECTIONS', g_op, g_rows);
  END AFTER STATEMENT;

END trg_inspections_compound;
/

SELECT trigger_name, trigger_type, status FROM user_triggers WHERE trigger_name = 'TRG_INSPECTIONS_COMPOUND';
SELECT name, text FROM user_errors WHERE name = 'TRG_INSPECTIONS_COMPOUND';
