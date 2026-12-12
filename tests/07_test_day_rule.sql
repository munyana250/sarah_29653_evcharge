/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 07_test_day_rule.sql
   Purpose   : Test the weekday and holiday rule on chosen dates, without changing the clock
   ========================================================== */
DECLARE
  v_count PLS_INTEGER;  v_before PLS_INTEGER;  v_id NUMBER;

  PROCEDURE try (p_date DATE, p_label VARCHAR2, p_sql VARCHAR2, p_expected VARCHAR2, p_category VARCHAR2) IS
  BEGIN
    prc_set_test_date(p_date);
    EXECUTE IMMEDIATE p_sql;                          -- test code only: fixed text
    prc_log_test('day rule', p_category, p_label, p_expected, 'allowed');
    DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 55) || 'allowed');
    ROLLBACK;
  EXCEPTION
    WHEN OTHERS THEN
      prc_log_test('day rule', p_category, p_label, p_expected, SQLERRM);
      DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 55) || SUBSTR(SQLERRM, 1, 190));
      ROLLBACK;
  END try;
BEGIN
  SELECT COUNT(*) INTO v_before FROM audit_log WHERE db_user = USER AND table_name <> 'APP_CONFIG';
  try(DATE '2026-12-16', 'INSERT on Wednesday 16 December 2026', q'[INSERT INTO site (facility_type_id) VALUES (4)]', 'ORA-20100', 'INVALID');
  try(DATE '2026-12-16', 'UPDATE on Wednesday 16 December 2026', q'[UPDATE tariff SET price_per_kwh_rwf = 1]', 'ORA-20100', 'INVALID');
  try(DATE '2026-12-16', 'DELETE on Wednesday 16 December 2026', q'[DELETE FROM payment]', 'ORA-20100', 'INVALID');
  try(DATE '2026-12-18', 'INSERT on Friday (last weekday)', q'[INSERT INTO site (facility_type_id) VALUES (4)]', 'ORA-20100', 'EDGE');
  try(DATE '2026-12-19', 'INSERT on Saturday, not a holiday', q'[INSERT INTO site (facility_type_id) VALUES (4)]', 'allowed', 'NORMAL');
  try(DATE '2026-12-20', 'INSERT on Sunday, not a holiday', q'[INSERT INTO site (facility_type_id) VALUES (4)]', 'allowed', 'NORMAL');
  try(DATE '2026-12-26', 'INSERT on Saturday 26 December, Boxing Day', q'[INSERT INTO site (facility_type_id) VALUES (4)]', 'ORA-20100', 'INVALID');
  try(DATE '2027-01-02', 'INSERT on Saturday 2 January 2027, holiday (new year)', q'[INSERT INTO site (facility_type_id) VALUES (4)]', 'ORA-20100', 'EDGE');
  try(DATE '2026-12-25', 'INSERT on Friday 25 December: weekday AND holiday', q'[INSERT INTO site (facility_type_id) VALUES (4)]', 'ORA-20100', 'EDGE');

  -- Every attempt is in the audit log, although every change was rolled back
  SELECT COUNT(*) - v_before INTO v_count FROM audit_log WHERE db_user = USER AND table_name <> 'APP_CONFIG';
  prc_log_test('audit log', 'ROLLBACK', '9 attempts give 9 audit rows after rollback', '9', v_count);

  -- The window of "the upcoming month"
  prc_log_test('fn_is_upcoming_holiday','NORMAL','On 12 Dec 2026, 1 Jan 2027 is in the upcoming month','Y', fn_is_upcoming_holiday(DATE '2027-01-01', DATE '2026-12-12'));
  prc_log_test('fn_is_upcoming_holiday','EDGE','On 31 Dec 2026, 1 Jan 2027 is still upcoming','Y', fn_is_upcoming_holiday(DATE '2027-01-01', DATE '2026-12-31'));
  prc_log_test('fn_is_upcoming_holiday','EDGE','On 1 Jan 2027, the upcoming month is February','N', fn_is_upcoming_holiday(DATE '2027-01-01', DATE '2027-01-01'));
  prc_log_test('fn_is_upcoming_holiday','EDGE','From 31 March, the window is April (30 days)','Y', fn_is_upcoming_holiday(DATE '2027-04-07', DATE '2027-03-31'));
  prc_log_test('fn_check_day','EDGE','29 March 2027, Easter Monday','HOLIDAY', fn_check_day(DATE '2027-03-29'));

  -- Compound trigger: a direct INSERT that avoids prc_record_payment still cannot overpay an invoice
  prc_set_test_date(DATE '2026-12-19');
  SELECT MIN(invoice_id) INTO v_id FROM invoice WHERE status = 'PAID';
  BEGIN
    INSERT INTO payment (invoice_id, amount_rwf, paid_at, method, status) VALUES (v_id, 1, SYSDATE, 'CASH', 'APPROVED');
    prc_log_test('trg_payment_compound','INVALID','Direct overpayment','ORA-20009','allowed');
  EXCEPTION WHEN OTHERS THEN prc_log_test('trg_payment_compound','INVALID','Direct overpayment','ORA-20009', SQLERRM); END;
  ROLLBACK;
  prc_set_test_date(NULL);
END;
/
PROMPT The test date must be off now (expected: no rows)
SELECT config_value FROM app_config WHERE config_key = 'TEST_DATE';
