/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 00_verify_everything.sql
   Purpose   : One click: check every part of the project and print PASS or FAIL
   ========================================================== */
-- Open this file in VS Code, choose the connection evcharge_sarah_admin, and click Run Script.
-- It changes nothing: every test change is rolled back. Only the audit log gets new rows.
-- Commit or roll back your own work first, because this script ends with ROLLBACK.
SET SERVEROUTPUT ON
DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_number  NUMBER;
  v_audit   NUMBER;
  v_driver  driver.driver_id%TYPE;
  v_station station.station_id%TYPE;
  v_session charging_session.session_id%TYPE;
  v_invoice invoice.invoice_id%TYPE;
  v_cost    NUMBER;
  v_amount  NUMBER;
  v_cursor  SYS_REFCURSOR;

  PROCEDURE title (p_text VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(CHR(10) || p_text);
  END title;

  PROCEDURE check_that (p_text VARCHAR2, p_ok BOOLEAN, p_detail VARCHAR2 DEFAULT NULL) IS
  BEGIN
    IF p_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(CASE WHEN p_ok THEN '  PASS  ' ELSE '  FAIL  ' END || RPAD(p_text, 58) || p_detail);
  END check_that;

  FUNCTION fn_number (p_sql VARCHAR2) RETURN NUMBER IS     -- fixed texts from this file only
    v_result NUMBER;
  BEGIN
    EXECUTE IMMEDIATE p_sql INTO v_result;
    RETURN v_result;
  END fn_number;

  PROCEDURE must_fail (p_text VARCHAR2, p_sql VARCHAR2, p_error VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    check_that(p_text, FALSE, 'the change was accepted');
  EXCEPTION
    WHEN OTHERS THEN check_that(p_text, INSTR(SQLERRM, p_error) > 0, SUBSTR(SQLERRM, 1, 95));
  END must_fail;
BEGIN
  title('PHASE III: DATABASE');
  check_that('Connected to the project PDB', SYS_CONTEXT('USERENV','CON_NAME') LIKE '%29653_SARAH_EVCHARGE_DB', SYS_CONTEXT('USERENV','CON_NAME'));
  v_number := fn_number(q'[SELECT COUNT(*) FROM user_tablespaces WHERE tablespace_name IN ('EVCHARGE_DATA','EVCHARGE_IDX','EVCHARGE_TEMP')]');
  check_that('Three tablespaces', v_number = 3, v_number);

  title('PHASE IV: TABLES AND DATA');
  v_number := fn_number('SELECT COUNT(*) FROM charging_session WHERE source_amount_usd IS NOT NULL');
  check_that('All 3,395 dataset sessions are loaded', v_number = 3395, v_number);
  v_number := fn_number(q'[SELECT COUNT(*) FROM user_constraints WHERE constraint_type IN ('P','R','U','C') AND (status <> 'ENABLED' OR validated <> 'VALIDATED' OR generated = 'GENERATED NAME')]');
  check_that('Every constraint is named, ENABLED and VALIDATED', v_number = 0, v_number || ' problems');
  v_number := fn_number('SELECT COUNT(*) FROM charging_session s LEFT JOIN driver d ON d.driver_id = s.driver_id WHERE d.driver_id IS NULL');
  check_that('No session without a driver', v_number = 0, v_number || ' orphans');
  prc_set_test_date(DATE '2026-12-19');                    -- a normal Saturday, so the day rule lets the tests pass through
  must_fail('A negative price is refused (CHECK)', 'UPDATE tariff SET price_per_kwh_rwf = -5', 'CK_TARIFF_PRICE');
  must_fail('A driver with sessions cannot be deleted (NO ACTION)', 'DELETE FROM driver WHERE driver_id = 30828105', 'ORA-02292');

  title('PHASE V: PL/SQL');
  v_number := fn_number(q'[SELECT COUNT(*) FROM user_objects WHERE status = 'INVALID']');
  check_that('Every object compiled', v_number = 0, v_number || ' invalid');
  check_that('fn_session_cost: 0.58 USD', fn_session_cost(4228788) = ROUND(0.58 * TO_NUMBER(fn_config_value('USD_TO_RWF'))), fn_session_cost(4228788) || ' RWF');
  -- A free driver and a free station, so the check also works while the app is in use
  SELECT MIN(driver_id) INTO v_driver FROM driver d
  WHERE  status = 'ACTIVE' AND NOT EXISTS (SELECT 1 FROM charging_session s WHERE s.driver_id = d.driver_id AND s.status = 'OPEN');
  SELECT MIN(station_id) INTO v_station FROM station WHERE status = 'AVAILABLE';
  prc_start_session(v_driver, v_station, v_session);
  check_that('prc_start_session opens a session', v_session IS NOT NULL, 'session ' || v_session);
  must_fail('A second car on the same station is refused',
            'DECLARE v NUMBER; BEGIN prc_start_session(' || v_driver || ',' || v_station || ', v); END;', 'ORA-20004');
  prc_end_session(v_session, 10, NULL, v_cost, v_invoice);
  check_that('prc_end_session makes an invoice', v_invoice IS NOT NULL AND v_cost > 0, v_cost || ' RWF for 10 kWh');
  v_amount := 1000;
  prc_record_payment(v_invoice, 'MOMO', NULL, 'Y', v_amount);
  check_that('prc_record_payment returns the balance (IN OUT)', v_amount = v_cost - 1000, v_amount || ' RWF still to pay');
  ROLLBACK;

  title('PHASE VI: RULE, AUDIT, SECURITY');
  SELECT COUNT(*) INTO v_audit FROM audit_log WHERE result = 'DENIED';
  prc_set_test_date(DATE '2026-12-16');
  must_fail('INSERT on a Wednesday is denied', 'INSERT INTO site (facility_type_id) VALUES (4)', 'ORA-20100');
  must_fail('UPDATE on a Wednesday is denied', 'UPDATE tariff SET price_per_kwh_rwf = 1', 'ORA-20100');
  must_fail('DELETE on a Wednesday is denied', 'DELETE FROM payment', 'ORA-20100');
  prc_set_test_date(DATE '2026-12-26');
  must_fail('INSERT on Boxing Day, a Saturday, is denied', 'INSERT INTO site (facility_type_id) VALUES (4)', 'ORA-20100');
  prc_set_test_date(DATE '2026-12-19');
  INSERT INTO site (facility_type_id) VALUES (4);
  check_that('INSERT on a normal Saturday is allowed', SQL%ROWCOUNT = 1, 'then rolled back');
  ROLLBACK;
  SELECT COUNT(*) - v_audit INTO v_number FROM audit_log WHERE result = 'DENIED';
  check_that('The 4 denied attempts are in the audit log', v_number = 4, v_number || ' new DENIED rows');
  prc_search_sessions(q'[web' OR '1'='1]', 'ENERGY_KWH', v_cursor);
  DECLARE
    v1 NUMBER; v2 NUMBER; v3 VARCHAR2(100); v4 DATE; v5 NUMBER; v6 NUMBER; v7 NUMBER;
  BEGIN
    FETCH v_cursor INTO v1, v2, v3, v4, v5, v6, v7;
    check_that('SQL injection finds nothing', v_cursor%NOTFOUND);
    CLOSE v_cursor;
  END;

  prc_set_test_date(NULL);
  title('RESULT: ' || v_pass || ' passed, ' || v_fail || ' failed. The test date is off again.');
EXCEPTION
  WHEN OTHERS THEN                                         -- never leave the test date on
    ROLLBACK;
    prc_set_test_date(NULL);
    DBMS_OUTPUT.PUT_LINE('STOPPED: ' || SQLERRM);
END;
/
