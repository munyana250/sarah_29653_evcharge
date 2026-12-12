/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_test_procedures.sql
   Purpose   : Normal, edge and invalid tests for every procedure
   ========================================================== */
EXEC prc_use_test_day(TRUE)
DECLARE
  c_driver  CONSTANT driver.driver_id%TYPE   := 30828105;
  c_station CONSTANT station.station_id%TYPE := 632920;
  v_session charging_session.session_id%TYPE;
  v_session2 charging_session.session_id%TYPE;
  v_invoice invoice.invoice_id%TYPE;
  v_cost    invoice.amount_rwf%TYPE;
  v_amount  NUMBER;                                   -- plain NUMBER, so that 10.5 really is 10.5
  v_half    payment.amount_rwf%TYPE;
  v_text    VARCHAR2(100);
BEGIN
  DELETE FROM payment;  DELETE FROM invoice;          -- same start every time; undone by the ROLLBACK at the end

  -- ===== prc_start_session =====
  prc_start_session(c_driver, c_station, v_session);
  SELECT s.status || ' / ' || t.status INTO v_text
  FROM   charging_session s JOIN station t ON t.station_id = s.station_id WHERE s.session_id = v_session;
  prc_log_test('prc_start_session','NORMAL','Active driver, available station','OPEN / IN_USE', v_text);
  BEGIN
    prc_start_session(35897499, c_station, v_session2); prc_log_test('prc_start_session','EDGE','Station already in use','ORA-20004','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_start_session','EDGE','Station already in use','ORA-20004', SQLERRM); END;
  BEGIN
    prc_start_session(c_driver, 582873, v_session2); prc_log_test('prc_start_session','EDGE','Driver already charging somewhere else','ORA-20005','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_start_session','EDGE','Driver already charging somewhere else','ORA-20005', SQLERRM); END;
  BEGIN
    prc_start_session(-1, 582873, v_session2); prc_log_test('prc_start_session','INVALID','Unknown driver','ORA-20005','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_start_session','INVALID','Unknown driver','ORA-20005', SQLERRM); END;
  BEGIN
    prc_start_session(35897499, -1, v_session2); prc_log_test('prc_start_session','INVALID','Unknown station','ORA-20004','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_start_session','INVALID','Unknown station','ORA-20004', SQLERRM); END;
  UPDATE driver SET status = 'SUSPENDED' WHERE driver_id = 35897499;
  BEGIN
    prc_start_session(35897499, 582873, v_session2); prc_log_test('prc_start_session','INVALID','Suspended driver','ORA-20005','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_start_session','INVALID','Suspended driver','ORA-20005', SQLERRM); END;

  -- ===== prc_end_session =====
  BEGIN
    prc_end_session(v_session, -1, NULL, v_cost, v_invoice); prc_log_test('prc_end_session','INVALID','Negative energy','ORA-20007','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_end_session','INVALID','Negative energy','ORA-20007', SQLERRM); END;
  BEGIN
    prc_end_session(v_session, 150.001, NULL, v_cost, v_invoice); prc_log_test('prc_end_session','EDGE','Just above the 150 kWh limit','ORA-20007','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_end_session','EDGE','Just above the 150 kWh limit','ORA-20007', SQLERRM); END;
  prc_end_session(v_session, 10, NULL, v_cost, v_invoice);
  SELECT s.status || ' / ' || t.status || ' / ' || i.status INTO v_text
  FROM   charging_session s JOIN station t ON t.station_id = s.station_id JOIN invoice i ON i.session_id = s.session_id WHERE s.session_id = v_session;
  prc_log_test('prc_end_session','NORMAL','10 kWh: session, station and invoice updated','CLOSED / AVAILABLE / UNPAID', v_text);
  BEGIN
    prc_end_session(v_session, 10, NULL, v_cost, v_invoice); prc_log_test('prc_end_session','INVALID','Session already closed','ORA-20006','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_end_session','INVALID','Session already closed','ORA-20006', SQLERRM); END;
  BEGIN
    prc_end_session(-1, 10, NULL, v_cost, v_invoice); prc_log_test('prc_end_session','INVALID','Session does not exist','ORA-20003','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_end_session','INVALID','Session does not exist','ORA-20003', SQLERRM); END;

  -- 0 kWh with a fault: no invoice, station out of service, ticket opened
  prc_start_session(c_driver, 582873, v_session2);
  prc_end_session(v_session2, 0, 'Cable damaged', v_cost, v_invoice);
  SELECT v_cost || ' / ' || NVL(TO_CHAR(v_invoice), 'no invoice') || ' / ' || t.status || ' / ' ||
         (SELECT COUNT(*) FROM maintenance_ticket m WHERE m.station_id = t.station_id) INTO v_text
  FROM   station t WHERE t.station_id = 582873;
  prc_log_test('prc_end_session','EDGE','0 kWh with a fault','0 / no invoice / OUT_OF_SERVICE / 1', v_text);

  -- ===== prc_generate_invoice =====
  prc_generate_invoice(4228788, v_invoice, v_cost);
  prc_log_test('prc_generate_invoice','NORMAL','Paid dataset session','856', v_cost);
  prc_generate_invoice(1366563, v_invoice, v_cost);
  prc_log_test('prc_generate_invoice','EDGE','Free session: amount 0 and no invoice','0 no invoice', v_cost || ' ' || NVL(TO_CHAR(v_invoice), 'no invoice'));
  BEGIN
    prc_generate_invoice(4228788, v_invoice, v_cost); prc_log_test('prc_generate_invoice','INVALID','Second invoice for one session','ORA-20010','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_generate_invoice','INVALID','Second invoice for one session','ORA-20010', SQLERRM); END;

  -- ===== prc_record_payment (IN OUT) =====
  SELECT invoice_id, amount_rwf INTO v_invoice, v_cost FROM invoice WHERE session_id = v_session;
  v_half := ROUND(v_cost / 2);
  v_amount := v_half;
  prc_record_payment(v_invoice, 'MOMO', 'TEST-1', 'N', v_amount);
  prc_log_test('prc_record_payment','EDGE','Provider declines: balance unchanged', v_cost, v_amount);
  v_amount := v_half;
  prc_record_payment(v_invoice, 'MOMO', 'TEST-2', 'Y', v_amount);
  SELECT v_amount || ' ' || status INTO v_text FROM invoice WHERE invoice_id = v_invoice;
  prc_log_test('prc_record_payment','NORMAL','Half payment: half goes in, the other half comes out', (v_cost - v_half) || ' PARTIALLY_PAID', v_text);
  BEGIN
    v_amount := 1; prc_record_payment(v_invoice, 'MOMO', 'TEST-2', 'Y', v_amount); prc_log_test('prc_record_payment','INVALID','Same provider reference twice','ORA-20009','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_record_payment','INVALID','Same provider reference twice','ORA-20009', SQLERRM); END;
  BEGIN
    v_amount := v_cost; prc_record_payment(v_invoice, 'MOMO', 'TEST-3', 'Y', v_amount); prc_log_test('prc_record_payment','INVALID','More than the balance','ORA-20009','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_record_payment','INVALID','More than the balance','ORA-20009', SQLERRM); END;
  BEGIN
    v_amount := 10.5; prc_record_payment(v_invoice, 'MOMO', 'TEST-4', 'Y', v_amount); prc_log_test('prc_record_payment','INVALID','Part of a franc','ORA-20009','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_record_payment','INVALID','Part of a franc','ORA-20009', SQLERRM); END;
  BEGIN
    v_amount := 10; prc_record_payment(v_invoice, 'CHEQUE', 'TEST-5', 'Y', v_amount); prc_log_test('prc_record_payment','INVALID','Method not accepted','ORA-20009','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_record_payment','INVALID','Method not accepted','ORA-20009', SQLERRM); END;
  v_amount := v_cost - v_half;
  prc_record_payment(v_invoice, 'CARD', 'TEST-6', 'Y', v_amount);
  SELECT v_amount || ' ' || status INTO v_text FROM invoice WHERE invoice_id = v_invoice;
  prc_log_test('prc_record_payment','EDGE','Pay exactly the balance','0 PAID', v_text);
  BEGIN
    v_amount := 10; prc_record_payment(-1, 'CASH', NULL, 'Y', v_amount); prc_log_test('prc_record_payment','INVALID','Invoice does not exist','ORA-20008','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('prc_record_payment','INVALID','Invoice does not exist','ORA-20008', SQLERRM); END;
  ROLLBACK;                                           -- the tests leave no business data behind
END;
/
EXEC prc_use_test_day(FALSE)
