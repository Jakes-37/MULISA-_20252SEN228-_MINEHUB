-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 03_fn_interval_for_score.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: CALCULATION function. Converts a risk score (1 to 100) into an inspection interval in days.
-- Called from: sp_record_inspection, sp_register_incident, pkg_minehub.refresh_all_risk_scores.
-- Errors: -20121 score is NULL or outside 1 to 100, -20129 unexpected error.

CREATE OR REPLACE FUNCTION fn_interval_for_score (p_score IN NUMBER)
  RETURN equipment.baseline_interval_days%TYPE IS
  e_bad_score EXCEPTION;
BEGIN
  IF p_score IS NULL OR p_score < pkg_minehub.c_score_min OR p_score > pkg_minehub.c_score_max THEN
    RAISE e_bad_score;
  END IF;
  IF p_score >= pkg_minehub.c_high_risk_min THEN
    RETURN pkg_minehub.c_interval_high;
  ELSIF p_score >= pkg_minehub.c_medium_risk_min THEN
    RETURN pkg_minehub.c_interval_medium;
  END IF;
  RETURN pkg_minehub.c_interval_low;
EXCEPTION
  WHEN e_bad_score THEN
    RAISE_APPLICATION_ERROR(-20121, 'fn_interval_for_score: score must be between ' ||
      pkg_minehub.c_score_min || ' and ' || pkg_minehub.c_score_max || '.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20129, 'fn_interval_for_score failed: ' || SQLERRM);
END fn_interval_for_score;
/
SELECT object_name, status FROM user_objects WHERE object_name = 'FN_INTERVAL_FOR_SCORE';
SELECT name, line, text FROM user_errors WHERE name = 'FN_INTERVAL_FOR_SCORE';
