/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 11_test_remaining.sql
   Purpose   : Day rule on all 13 tables, and normal, edge and invalid tests of the remaining subprograms
   ========================================================== */
-- PART 1: the day rule on EVERY protected table. The statements touch no rows (WHERE 1 = 0), but a statement-level
-- trigger fires anyway, so all 39 combinations (13 tables x INSERT, UPDATE, DELETE) are tested without changing data.
DECLARE
  v_before PLS_INTEGER;  v_after PLS_INTEGER;

  PROCEDURE try_all (p_date DATE, p_label VARCHAR2, p_expected VARCHAR2, p_category VARCHAR2) IS
    v_allowed PLS_INTEGER := 0;  v_denied PLS_INTEGER := 0;  v_other PLS_INTEGER := 0;

    PROCEDURE try_one (p_sql VARCHAR2) IS
    BEGIN
      EXECUTE IMMEDIATE p_sql;                        -- test code only: names come from the data dictionary
      v_allowed := v_allowed + 1;
    EXCEPTION
      WHEN OTHERS THEN
        IF SQLCODE = pkg_errors.c_day_not_allowed THEN v_denied := v_denied + 1; ELSE v_other := v_other + 1; END IF;
    END try_one;
  BEGIN
    prc_set_test_date(p_date);
    FOR t IN (SELECT g.table_name, c.column_name
              FROM   user_triggers g
              JOIN   user_tab_columns c ON c.table_name = g.table_name
              WHERE  c.column_id = (SELECT MAX(column_id) FROM user_tab_columns x WHERE x.table_name = g.table_name)) LOOP
      try_one('INSERT INTO ' || t.table_name || ' SELECT * FROM ' || t.table_name || ' WHERE 1 = 0');
      try_one('UPDATE ' || t.table_name || ' SET ' || t.column_name || ' = ' || t.column_name || ' WHERE 1 = 0');
      try_one('DELETE FROM ' || t.table_name || ' WHERE 1 = 0');
    END LOOP;
    ROLLBACK;
    prc_log_test('day rule, all tables', p_category, p_label, p_expected,
                 v_denied || ' denied, ' || v_allowed || ' allowed, ' || v_other || ' other errors');
  END try_all;
BEGIN
  SELECT COUNT(*) INTO v_before FROM audit_log WHERE table_name <> 'APP_CONFIG';
  try_all(DATE '2026-12-16', '13 tables on a Wednesday',        '39 denied, 0 allowed, 0 other errors', 'INVALID');
  try_all(DATE '2026-12-26', '13 tables on a Saturday holiday', '39 denied, 0 allowed, 0 other errors', 'EDGE');
  try_all(DATE '2026-12-19', '13 tables on a normal Saturday',  '0 denied, 39 allowed, 0 other errors', 'NORMAL');
  SELECT COUNT(*) INTO v_after FROM audit_log WHERE table_name <> 'APP_CONFIG';
  -- 3 days x 39 attempts = 117. On the allowed day, DELETE on DRIVER and on SITE also cascade to DRIVER_SITE,
  -- and the trigger of DRIVER_SITE logs that too: 2 more rows.
  prc_log_test('audit log', 'NORMAL', '117 attempts and 2 cascades give 119 audit rows', '119', v_after - v_before);
  prc_set_test_date(NULL);
END;
/

-- PART 2: subprograms of the rule and the audit
DECLARE
  v_before PLS_INTEGER;  v_after PLS_INTEGER;  v_text VARCHAR2(400);

  PROCEDURE check_value (p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_expr VARCHAR2, p_expected VARCHAR2) IS
    v_actual VARCHAR2(400);
  BEGIN
    EXECUTE IMMEDIATE 'BEGIN :r := ' || p_expr || '; END;' USING OUT v_actual;   -- test code only: fixed text
    prc_log_test(p_sub, p_cat, p_desc, p_expected, NVL(v_actual, 'NULL'));
  EXCEPTION
    WHEN OTHERS THEN prc_log_test(p_sub, p_cat, p_desc, p_expected, SQLERRM);
  END check_value;

  PROCEDURE check_call (p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_call VARCHAR2, p_expected VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE 'BEGIN ' || p_call || '; END;';
    prc_log_test(p_sub, p_cat, p_desc, p_expected, 'no error');
  EXCEPTION
    WHEN OTHERS THEN prc_log_test(p_sub, p_cat, p_desc, p_expected, SQLERRM);
  END check_call;
BEGIN
  -- fn_now
  UPDATE app_config SET config_value = 'UTC' WHERE config_key = 'BUSINESS_TZ';
  check_value('fn_now','EDGE','Another time zone in APP_CONFIG: UTC + 0', q'[ROUND((fn_now - CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE)) * 24)]', '0');
  DELETE FROM app_config WHERE config_key = 'BUSINESS_TZ';
  check_value('fn_now','INVALID','The time zone setting is missing', q'[TO_CHAR(fn_now)]', 'ORA-20001');
  ROLLBACK;

  -- fn_business_date and prc_set_test_date
  check_value('fn_business_date','NORMAL','No test date: today in Kigali', q'[CASE WHEN fn_business_date = TRUNC(fn_now) THEN 'today' ELSE 'other' END]', 'today');
  prc_set_test_date(TO_DATE('2026-12-31 23:59','YYYY-MM-DD HH24:MI'));
  check_value('prc_set_test_date','EDGE','31 December 23:59: the time part is removed', q'[TO_CHAR(fn_business_date,'YYYY-MM-DD HH24:MI')]', '2026-12-31 00:00');
  prc_set_test_date(DATE '2026-12-16');
  check_value('prc_set_test_date','NORMAL','The rule uses the chosen date', q'[TO_CHAR(fn_business_date,'YYYY-MM-DD')]', '2026-12-16');
  check_value('fn_business_date','EDGE','A test date replaces today', q'[TO_CHAR(fn_business_date,'YYYY-MM-DD')]', '2026-12-16');
  check_value('fn_check_day','EDGE','No date given: the rule date is used (Wednesday)', 'fn_check_day(NULL)', 'WEEKDAY');
  prc_set_test_date(NULL);
  check_call('prc_set_test_date','INVALID','Text that is not a date', q'[prc_set_test_date(TO_DATE('tomorrow','YYYY-MM-DD'))]', 'ORA-01841');
  INSERT INTO app_config (config_key, config_value, description) VALUES ('TEST_DATE', 'tomorrow', 'wrong on purpose');
  check_value('fn_business_date','INVALID','A wrong value in APP_CONFIG', 'TO_CHAR(fn_business_date)', 'ORA-20099');
  ROLLBACK;

  -- fn_check_day and fn_is_upcoming_holiday
  check_value('fn_check_day','NORMAL','Wednesday 16 December 2026', q'[fn_check_day(DATE '2026-12-16')]', 'WEEKDAY');
  check_value('fn_check_day','NORMAL','Saturday 19 December 2026', q'[fn_check_day(DATE '2026-12-19')]', 'ALLOWED');
  check_call ('fn_check_day','INVALID','Text that is not a date', q'[DBMS_OUTPUT.PUT_LINE(fn_check_day(TO_DATE('x','YYYY-MM-DD')))]', 'ORA-01841');
  check_value('fn_is_upcoming_holiday','INVALID','No date: never a holiday', q'[fn_is_upcoming_holiday(NULL, DATE '2026-12-12')]', 'N');

  -- prc_log_audit
  SELECT COUNT(*) INTO v_before FROM audit_log;
  prc_log_audit('SITE', 'INSERT', 'ALLOWED', 1, 'Test of prc_log_audit');
  SELECT COUNT(*) INTO v_after FROM audit_log;
  prc_log_test('prc_log_audit','NORMAL','One call saves one row','1', v_after - v_before);
  prc_log_audit('SITE', 'INSERT', 'ALLOWED', 0, RPAD('Test of the longest message', 400, '.'));
  SELECT LENGTH(message) INTO v_text FROM audit_log ORDER BY audit_id DESC FETCH FIRST 1 ROW ONLY;
  prc_log_test('prc_log_audit','EDGE','A message of exactly 400 characters','400', v_text);
  check_call('prc_log_audit','INVALID','A result that is not ALLOWED or DENIED', q'[prc_log_audit('SITE','INSERT','MAYBE')]', 'ORA-20099');

  -- prc_enforce_day_rule
  prc_set_test_date(DATE '2026-12-19');
  check_call('prc_enforce_day_rule','NORMAL','Saturday', q'[prc_enforce_day_rule('SITE','INSERT')]', 'no error');
  SELECT COUNT(*) INTO v_before FROM audit_log;
  prc_enforce_day_rule('SITE', 'INSERT', p_log_allowed => FALSE);
  SELECT COUNT(*) INTO v_after FROM audit_log;
  prc_log_test('prc_enforce_day_rule','EDGE','The caller logs the success itself: no row here','0', v_after - v_before);
  prc_set_test_date(DATE '2026-12-16');
  check_call('prc_enforce_day_rule','INVALID','Wednesday', q'[prc_enforce_day_rule('SITE','INSERT')]', 'ORA-20100');
  prc_set_test_date(NULL);

  -- pkg_errors
  check_call('pkg_errors.prc_raise_unexpected','NORMAL','Our own error keeps its number', q'[RAISE_APPLICATION_ERROR(-20005,'own message'); EXCEPTION WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('test')]', 'ORA-20005: own message');
  check_call('pkg_errors.prc_raise_unexpected','EDGE','No subprogram name given', q'[RAISE ZERO_DIVIDE; EXCEPTION WHEN OTHERS THEN pkg_errors.prc_raise_unexpected(NULL)]', 'ORA-20099');
  check_call('pkg_errors.prc_raise_unexpected','INVALID','An Oracle error gets a clear message', q'[RAISE ZERO_DIVIDE; EXCEPTION WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('test')]', 'ORA-20099: Unexpected problem in test');
END;
/

-- PART 3: the staff's door (pkg_charging), the search, and the compound trigger
EXEC prc_use_test_day(TRUE)
DECLARE
  v_session NUMBER;  v_cost NUMBER;  v_invoice NUMBER;  v_amount NUMBER;  v_count PLS_INTEGER;  v_text VARCHAR2(200);
  v_cursor SYS_REFCURSOR;
  v_driver NUMBER; v_site VARCHAR2(100); v_start DATE; v_hours NUMBER; v_kwh NUMBER; v_rwf NUMBER;
BEGIN
  pkg_charging.prc_start_session(30828105, 632920, v_session);
  SELECT status INTO v_text FROM charging_session WHERE session_id = v_session;
  prc_log_test('pkg_charging.prc_start_session','NORMAL','Active driver, available station','OPEN', v_text);
  BEGIN
    pkg_charging.prc_start_session(35897499, 632920, v_count);
    prc_log_test('pkg_charging.prc_start_session','EDGE','Station already in use','ORA-20004','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.prc_start_session','EDGE','Station already in use','ORA-20004', SQLERRM); END;
  BEGIN
    pkg_charging.prc_start_session(-1, 582873, v_count);
    prc_log_test('pkg_charging.prc_start_session','INVALID','Unknown driver','ORA-20005','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.prc_start_session','INVALID','Unknown driver','ORA-20005', SQLERRM); END;

  BEGIN
    pkg_charging.prc_end_session(v_session, -1, NULL, v_cost, v_invoice);
    prc_log_test('pkg_charging.prc_end_session','INVALID','Negative energy','ORA-20007','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.prc_end_session','INVALID','Negative energy','ORA-20007', SQLERRM); END;
  pkg_charging.prc_end_session(v_session, 150, NULL, v_cost, v_invoice);
  SELECT status INTO v_text FROM charging_session WHERE session_id = v_session;
  prc_log_test('pkg_charging.prc_end_session','EDGE','Exactly the limit of 150 kWh','CLOSED', v_text);
  prc_log_test('pkg_charging.prc_end_session','NORMAL','The cost is the amount of the invoice', fn_invoice_balance(v_invoice), v_cost);

  v_amount := v_cost;
  pkg_charging.prc_record_payment(v_invoice, 'CASH', NULL, 'Y', v_amount);
  prc_log_test('pkg_charging.prc_record_payment','NORMAL','Paying everything leaves a balance of 0','0', v_amount);
  BEGIN
    v_amount := 1;
    pkg_charging.prc_record_payment(v_invoice, 'CASH', NULL, 'Y', v_amount);
    prc_log_test('pkg_charging.prc_record_payment','INVALID','The invoice is already paid','ORA-20009','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.prc_record_payment','INVALID','The invoice is already paid','ORA-20009', SQLERRM); END;

  pkg_charging.prc_mark_overdue(NULL, v_count);
  prc_log_test('pkg_charging.prc_mark_overdue','INVALID','No date: today is used, nothing is overdue','0', v_count);
  pkg_charging.prc_reconcile_payments(DATE '1900-01-01', v_count);
  prc_log_test('pkg_charging.prc_reconcile_payments','INVALID','A date before every payment changes nothing','0', v_count);

  -- The search: lower case column name still works
  prc_search_sessions('web', 'energy_kwh', v_cursor);
  FETCH v_cursor INTO v_session, v_driver, v_site, v_start, v_hours, v_kwh, v_rwf;
  prc_log_test('prc_search_sessions','EDGE','Sort column in lower case','rows returned', CASE WHEN v_cursor%FOUND THEN 'rows returned' ELSE 'no rows' END);
  CLOSE v_cursor;

  -- The compound trigger counts rows, and a FAILED payment never overpays
  UPDATE payment SET status = status WHERE payment_id IN (SELECT payment_id FROM payment FETCH FIRST 5 ROWS ONLY);
  SELECT rows_affected INTO v_count FROM audit_log WHERE table_name = 'PAYMENT' ORDER BY audit_id DESC FETCH FIRST 1 ROW ONLY;
  prc_log_test('trg_payment_compound','NORMAL','An UPDATE of 5 payments gives one audit row with 5','5', v_count);
  INSERT INTO payment (invoice_id, amount_rwf, paid_at, method, status) VALUES (v_invoice, 1, fn_now, 'CASH', 'FAILED');
  prc_log_test('trg_payment_compound','EDGE','A failed attempt on a paid invoice is kept','1', SQL%ROWCOUNT);
  ROLLBACK;
END;
/
EXEC prc_use_test_day(FALSE)
PROMPT The test date must be off now (expected: no rows)
SELECT config_value FROM app_config WHERE config_key = 'TEST_DATE';
