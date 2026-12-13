-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 04_fn_calculate_rbi_score.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: CALCULATION function. Risk score 1 to 100 of a machine =
--   base points + mine environment factor + age points + incident points (last 12 months)
--   + defect points from CRITICAL_FAIL and MINOR_DEFECT inspections (last 12 months), limited to 1..100.
-- All point values come from the constants in pkg_minehub. The function only reads data.
-- Called from: sp_record_inspection, sp_register_incident, pkg_minehub.refresh_all_risk_scores.
-- Errors: -20131 machine not found, -20139 unexpected error.

CREATE OR REPLACE FUNCTION fn_calculate_rbi_score (p_equipment_id IN equipment.equipment_id%TYPE)
  RETURN equipment.risk_score%TYPE IS
  v_purchase  equipment.purchase_date%TYPE;
  v_env       mine_types.env_severity_factor%TYPE;
  v_age_pts   NUMBER := 0;
  v_inc_count PLS_INTEGER;
  v_inc_pts   NUMBER;
  v_def_pts   NUMBER;
  v_since     DATE := ADD_MONTHS(TRUNC(SYSDATE), -pkg_minehub.c_history_months);
  v_score     NUMBER;
BEGIN
  SELECT purchase_date INTO v_purchase FROM equipment WHERE equipment_id = p_equipment_id;
  v_env := fn_get_env_factor(p_equipment_id);

  IF v_purchase IS NOT NULL THEN
    v_age_pts := LEAST(pkg_minehub.c_age_max_points,
                       GREATEST(0, TRUNC(MONTHS_BETWEEN(SYSDATE, v_purchase) / 12)) * pkg_minehub.c_age_points_per_year);
  END IF;

  SELECT COUNT(*) INTO v_inc_count
    FROM safety_incidents
   WHERE equipment_id = p_equipment_id AND incident_date >= v_since;
  v_inc_pts := LEAST(pkg_minehub.c_incident_max_points, v_inc_count * pkg_minehub.c_points_per_incident);

  SELECT NVL(SUM(CASE result_status
                   WHEN pkg_minehub.c_result_critical THEN pkg_minehub.c_points_critical
                   WHEN pkg_minehub.c_result_minor    THEN pkg_minehub.c_points_minor
                   ELSE 0
                 END), 0)
    INTO v_def_pts
    FROM equipment_inspections
   WHERE equipment_id = p_equipment_id AND inspection_date >= v_since;
  v_def_pts := LEAST(pkg_minehub.c_defect_max_points, v_def_pts);

  v_score := pkg_minehub.c_base_points + v_env + v_age_pts + v_inc_pts + v_def_pts;
  RETURN ROUND(LEAST(pkg_minehub.c_score_max, GREATEST(pkg_minehub.c_score_min, v_score)));
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20131, 'fn_calculate_rbi_score: equipment ' || p_equipment_id || ' was not found.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20139, 'fn_calculate_rbi_score failed: ' || SQLERRM);
END fn_calculate_rbi_score;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'FN_CALCULATE_RBI_SCORE';
SELECT name, line, text FROM user_errors WHERE name = 'FN_CALCULATE_RBI_SCORE';
