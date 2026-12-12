/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 01_test_functions.sql
   Purpose   : Normal, edge and invalid tests for every function
   ========================================================== */
EXEC prc_use_test_day(TRUE)
DECLARE
  v_id      NUMBER;
  v_invoice NUMBER;

  -- Runs one expression and records its value, or its error message.
  PROCEDURE check_value (p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_expr VARCHAR2, p_expected VARCHAR2) IS
    v_actual VARCHAR2(400);
  BEGIN
    EXECUTE IMMEDIATE 'BEGIN :r := ' || p_expr || '; END;' USING OUT v_actual;   -- test code only: fixed text, no user input
    prc_log_test(p_sub, p_cat, p_desc, p_expected, NVL(v_actual, 'NULL'));
  EXCEPTION
    WHEN OTHERS THEN prc_log_test(p_sub, p_cat, p_desc, p_expected, SQLERRM);
  END check_value;
BEGIN
  check_value('fn_config_value','NORMAL', 'Existing setting',              q'[fn_config_value('PEAK_START_HOUR')]', '17');
  check_value('fn_config_value','EDGE',   'Key in lower case still works', q'[fn_config_value('peak_start_hour')]', '17');
  check_value('fn_config_value','INVALID','Unknown setting',               q'[fn_config_value('NOPE')]', 'ORA-20001');
  check_value('fn_now','NORMAL', 'Kigali time is UTC + 2 hours', q'[ROUND((fn_now - CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE)) * 24)]', '2');

  check_value('fn_active_tariff','NORMAL', '10:00 is off-peak', q'[fn_active_tariff(TO_DATE('2026-12-10 10:00','YYYY-MM-DD HH24:MI'))]', '1');
  check_value('fn_active_tariff','EDGE',   '16:59 is still off-peak', q'[fn_active_tariff(TO_DATE('2026-12-10 16:59','YYYY-MM-DD HH24:MI'))]', '1');
  check_value('fn_active_tariff','EDGE',   '17:00 is peak (first minute)', q'[fn_active_tariff(TO_DATE('2026-12-10 17:00','YYYY-MM-DD HH24:MI'))]', '2');
  check_value('fn_active_tariff','EDGE',   '23:00 is off-peak again', q'[fn_active_tariff(TO_DATE('2026-12-10 23:00','YYYY-MM-DD HH24:MI'))]', '1');
  check_value('fn_active_tariff','INVALID','Date before the first tariff', q'[fn_active_tariff(DATE '2015-01-01')]', 'ORA-20002');
  check_value('fn_active_tariff','INVALID','No date at all', q'[fn_active_tariff(NULL)]', 'ORA-20002');

  -- 0.58 USD x 1476.1896 = 856.19, rounded to 856
  check_value('fn_session_cost','NORMAL', 'Dataset session: 0.58 USD to RWF', 'fn_session_cost(4228788)', '856');
  check_value('fn_session_cost','EDGE',   'Free dataset session costs 0', 'fn_session_cost(1366563)', '0');
  INSERT INTO charging_session (driver_id, station_id, started_at, ended_at, energy_kwh, status)
  VALUES (30828105, 632920, TO_DATE('2026-12-10 18:00','YYYY-MM-DD HH24:MI'), TO_DATE('2026-12-10 19:00','YYYY-MM-DD HH24:MI'), 10, 'CLOSED')
  RETURNING session_id INTO v_id;
  check_value('fn_session_cost','NORMAL', 'Our session: 10 kWh at peak price 300', 'fn_session_cost(' || v_id || ')', '3000');
  INSERT INTO charging_session (driver_id, station_id, started_at) VALUES (30828105, 632920, fn_now) RETURNING session_id INTO v_id;
  check_value('fn_session_cost','INVALID','Session still open', 'fn_session_cost(' || v_id || ')', 'ORA-20006');
  check_value('fn_session_cost','INVALID','Session does not exist', 'fn_session_cost(-1)', 'ORA-20003');
  check_value('fn_is_station_available','NORMAL', 'Station AVAILABLE', 'fn_is_station_available(582873)', 'Y');
  UPDATE station SET status = 'OUT_OF_SERVICE' WHERE station_id = 582873;
  check_value('fn_is_station_available','EDGE',   'Station out of service', 'fn_is_station_available(582873)', 'N');
  check_value('fn_is_station_available','INVALID','Unknown station', 'fn_is_station_available(-1)', 'N');

  INSERT INTO charging_session (driver_id, station_id, started_at, ended_at, energy_kwh, status)
  VALUES (30828105, 632920, DATE '2026-12-01', DATE '2026-12-01' + 1/24, 4, 'CLOSED') RETURNING session_id INTO v_id;
  INSERT INTO invoice (session_id, tariff_id, amount_rwf, issued_at, due_date)
  VALUES (v_id, 1, 1000, DATE '2026-12-01', DATE '2026-12-15') RETURNING invoice_id INTO v_invoice;
  check_value('fn_invoice_balance','NORMAL', 'Nothing paid yet', 'fn_invoice_balance(' || v_invoice || ')', '1000');
  INSERT INTO payment (invoice_id, amount_rwf, paid_at, method, status) VALUES (v_invoice, 400, DATE '2026-12-02', 'CASH', 'APPROVED');
  INSERT INTO payment (invoice_id, amount_rwf, paid_at, method, status) VALUES (v_invoice, 600, DATE '2026-12-02', 'CARD', 'FAILED');
  check_value('fn_invoice_balance','EDGE',   'A failed payment does not reduce the balance', 'fn_invoice_balance(' || v_invoice || ')', '600');
  check_value('fn_invoice_balance','INVALID','Invoice does not exist', 'fn_invoice_balance(-1)', 'ORA-20008');
  ROLLBACK;
END;
/
EXEC prc_use_test_day(FALSE)
