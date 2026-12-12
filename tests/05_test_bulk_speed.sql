/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 05_test_bulk_speed.sql
   Purpose   : Compare row-by-row processing with BULK COLLECT and FORALL
   ========================================================== */
-- The same 3,395 sessions are copied to a scratch table, 10 times each way.
DROP TABLE IF EXISTS tmp_speed PURGE;
CREATE TABLE tmp_speed (session_id NUMBER, energy_kwh NUMBER) TABLESPACE evcharge_data;
DECLARE
  CURSOR cur_sessions IS SELECT session_id, energy_kwh FROM charging_session;
  TYPE t_rows IS TABLE OF cur_sessions%ROWTYPE;
  v_rows t_rows; v_start PLS_INTEGER; v_slow PLS_INTEGER; v_fast PLS_INTEGER;
BEGIN
  v_start := DBMS_UTILITY.GET_TIME;
  FOR n IN 1 .. 10 LOOP
    FOR r IN cur_sessions LOOP
      INSERT INTO tmp_speed VALUES (r.session_id, r.energy_kwh);       -- one trip to the SQL engine per row
    END LOOP;
  END LOOP;
  v_slow := DBMS_UTILITY.GET_TIME - v_start;
  ROLLBACK;
  v_start := DBMS_UTILITY.GET_TIME;
  FOR n IN 1 .. 10 LOOP
    OPEN cur_sessions;
    LOOP
      FETCH cur_sessions BULK COLLECT INTO v_rows LIMIT 100;
      EXIT WHEN v_rows.COUNT = 0;
      FORALL i IN 1 .. v_rows.COUNT INSERT INTO tmp_speed VALUES (v_rows(i).session_id, v_rows(i).energy_kwh);
    END LOOP;
    CLOSE cur_sessions;
  END LOOP;
  v_fast := DBMS_UTILITY.GET_TIME - v_start;
  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('Row by row   : ' || v_slow * 10 || ' ms for 33,950 rows');
  DBMS_OUTPUT.PUT_LINE('Bulk (by 100): ' || v_fast * 10 || ' ms for 33,950 rows');
END;
/
DROP TABLE tmp_speed PURGE;
