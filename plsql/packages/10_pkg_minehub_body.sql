-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 10_pkg_minehub_body.sql
-- Run as: jakes_admin in b_20252sen228_jakes_minehub_db
-- Purpose: package body. PRIVATE subprograms (not in the specification, so hidden from other users):
--   valid_batch_size (input check) and log_message (job messages).
-- PUBLIC: refresh_all_risk_scores (explicit cursor + BULK COLLECT LIMIT + FORALL), run_daily_job, count_overdue.
-- Run AFTER the functions and procedures (scripts 02 to 09), because the body calls them.
-- Errors: -20501 invalid batch size, -20502 refresh failed, -20503 daily job failed,
--         -20511 mine not found, -20519 unexpected error in count_overdue.

CREATE OR REPLACE PACKAGE BODY pkg_minehub AS

  c_default_batch CONSTANT PLS_INTEGER := 50;
  c_max_batch     CONSTANT PLS_INTEGER := 1000;

  ---------------------------------------------------------------
  -- PRIVATE
  ---------------------------------------------------------------
  FUNCTION valid_batch_size (p_size IN PLS_INTEGER) RETURN PLS_INTEGER IS
  BEGIN
    IF p_size IS NULL OR p_size < 1 OR p_size > c_max_batch THEN
      RAISE_APPLICATION_ERROR(-20501, 'Batch size must be between 1 and ' || c_max_batch || '.');
    END IF;
    RETURN p_size;
  END valid_batch_size;

  PROCEDURE log_message (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') || ' pkg_minehub: ' || p_text);
  END log_message;

  ---------------------------------------------------------------
  -- PUBLIC
  ---------------------------------------------------------------
  PROCEDURE refresh_all_risk_scores (p_batch_size   IN  PLS_INTEGER DEFAULT 50,
                                     p_rows_updated OUT PLS_INTEGER) IS
    CURSOR cur_equipment IS
      SELECT equipment_id
        FROM equipment
       WHERE current_status <> c_status_out
       ORDER BY equipment_id;

    TYPE t_id_tab       IS TABLE OF equipment.equipment_id%TYPE           INDEX BY PLS_INTEGER;
    TYPE t_score_tab    IS TABLE OF equipment.risk_score%TYPE             INDEX BY PLS_INTEGER;
    TYPE t_interval_tab IS TABLE OF equipment.baseline_interval_days%TYPE INDEX BY PLS_INTEGER;
    t_ids       t_id_tab;
    t_scores    t_score_tab;
    t_intervals t_interval_tab;
    v_limit     PLS_INTEGER;
  BEGIN
    p_rows_updated := 0;
    SAVEPOINT sp_refresh_start;
    v_limit := valid_batch_size(p_batch_size);

    OPEN cur_equipment;
    LOOP
      FETCH cur_equipment BULK COLLECT INTO t_ids LIMIT v_limit;
      EXIT WHEN t_ids.COUNT = 0;

      FOR i IN 1 .. t_ids.COUNT LOOP
        t_scores(i)    := fn_calculate_rbi_score(t_ids(i));
        t_intervals(i) := fn_interval_for_score(t_scores(i));
      END LOOP;

      FORALL i IN 1 .. t_ids.COUNT
        UPDATE equipment
           SET risk_score             = t_scores(i),
               baseline_interval_days = t_intervals(i)
         WHERE equipment_id = t_ids(i);
      p_rows_updated := p_rows_updated + SQL%ROWCOUNT;
    END LOOP;
    CLOSE cur_equipment;
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_equipment%ISOPEN THEN
        CLOSE cur_equipment;
      END IF;
      ROLLBACK TO SAVEPOINT sp_refresh_start;
      p_rows_updated := 0;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
      RAISE_APPLICATION_ERROR(-20502, 'refresh_all_risk_scores failed: ' || SQLERRM);
  END refresh_all_risk_scores;

  PROCEDURE run_daily_job (p_equipment_flagged OUT PLS_INTEGER,
                           p_alerts_created    OUT PLS_INTEGER,
                           p_risk_rows_updated OUT PLS_INTEGER) IS
  BEGIN
    p_equipment_flagged := 0;
    p_alerts_created    := 0;
    p_risk_rows_updated := 0;
    SAVEPOINT sp_daily_job_start;

    sp_process_overdue_inspections(p_equipment_flagged, p_alerts_created);
    refresh_all_risk_scores(c_default_batch, p_risk_rows_updated);
    COMMIT;   -- top-level entry point (called by the job): the whole job commits as one unit
    log_message('flagged=' || p_equipment_flagged || ', alerts=' || p_alerts_created ||
                ', risk rows=' || p_risk_rows_updated);
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK TO SAVEPOINT sp_daily_job_start;
      p_equipment_flagged := 0;
      p_alerts_created    := 0;
      p_risk_rows_updated := 0;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
      RAISE_APPLICATION_ERROR(-20503, 'run_daily_job failed: ' || SQLERRM);
  END run_daily_job;

  FUNCTION count_overdue (p_mine_id IN mines.mine_id%TYPE DEFAULT NULL) RETURN PLS_INTEGER IS
    e_unknown_mine EXCEPTION;
    v_known PLS_INTEGER;
    v_count PLS_INTEGER;
  BEGIN
    IF p_mine_id IS NOT NULL THEN
      SELECT COUNT(*) INTO v_known FROM mines WHERE mine_id = p_mine_id;
      IF v_known = 0 THEN
        RAISE e_unknown_mine;
      END IF;
    END IF;

    SELECT COUNT(*) INTO v_count
      FROM equipment
     WHERE next_inspection_due < TRUNC(SYSDATE)
       AND current_status <> c_status_out
       AND (p_mine_id IS NULL OR mine_id = p_mine_id);
    RETURN v_count;
  EXCEPTION
    WHEN e_unknown_mine THEN
      RAISE_APPLICATION_ERROR(-20511, 'count_overdue: mine ' || p_mine_id || ' was not found.');
    WHEN OTHERS THEN
      IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
      RAISE_APPLICATION_ERROR(-20519, 'count_overdue failed: ' || SQLERRM);
  END count_overdue;

END pkg_minehub;
/
SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PKG_MINEHUB';
SELECT name, type, line, text FROM user_errors WHERE name = 'PKG_MINEHUB';
