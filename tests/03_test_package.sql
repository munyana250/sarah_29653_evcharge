/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 03_test_package.sql
   Purpose   : Tests for the back-office part of pkg_charging
   ========================================================== */
EXEC prc_use_test_day(TRUE)
DECLARE
  v_count PLS_INTEGER;  v_total NUMBER;  v_expected PLS_INTEGER;  v_text VARCHAR2(200);
  v_session NUMBER;  v_invoice NUMBER;  v_cost NUMBER;  v_ticket NUMBER;  v_amount NUMBER;
BEGIN
  DELETE FROM payment; DELETE FROM invoice;           -- clean start; undone by the ROLLBACK below

  SELECT COUNT(*) INTO v_expected FROM charging_session WHERE source_amount_usd > 0;
  pkg_charging.prc_run_billing(DATE '2014-11-01', DATE '2015-11-01', v_count, v_total);
  prc_log_test('pkg_charging.prc_run_billing','NORMAL','All paid dataset sessions are billed', v_expected, v_count);
  SELECT COUNT(*) INTO v_count FROM payment WHERE method = 'SOURCE';
  prc_log_test('pkg_charging.prc_run_billing','NORMAL','One payment per dataset invoice', v_expected, v_count);
  pkg_charging.prc_run_billing(DATE '2014-11-01', DATE '2015-11-01', v_count, v_total);
  prc_log_test('pkg_charging.prc_run_billing','EDGE','Second run bills nothing twice', '0 / 0', v_count || ' / ' || v_total);
  BEGIN
    pkg_charging.prc_run_billing(DATE '2015-11-01', DATE '2014-11-01', v_count, v_total);
    prc_log_test('pkg_charging.prc_run_billing','INVALID','Start date after end date','ORA-20011','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.prc_run_billing','INVALID','Start date after end date','ORA-20011', SQLERRM); END;

  pkg_charging.prc_start_session(30828105, 632920, v_session);
  pkg_charging.prc_end_session(v_session, 8, 'Screen is broken', v_cost, v_invoice);
  prc_log_test('pkg_charging.fn_driver_balance','NORMAL','Driver owes the new invoice', v_cost, pkg_charging.fn_driver_balance(30828105));
  prc_log_test('pkg_charging.fn_driver_balance','EDGE','Driver with no debt', '0', pkg_charging.fn_driver_balance(35897499));
  BEGIN
    v_total := pkg_charging.fn_driver_balance(-1); prc_log_test('pkg_charging.fn_driver_balance','INVALID','Unknown driver','ORA-20005','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.fn_driver_balance','INVALID','Unknown driver','ORA-20005', SQLERRM); END;

  SELECT due_date INTO v_text FROM invoice WHERE invoice_id = v_invoice;
  pkg_charging.prc_mark_overdue(fn_now, v_count);
  prc_log_test('pkg_charging.prc_mark_overdue','EDGE','Not yet due: nothing changes','0', v_count);
  pkg_charging.prc_mark_overdue(fn_now + 15, v_count);
  prc_log_test('pkg_charging.prc_mark_overdue','NORMAL','15 days later: one overdue invoice','1', v_count);
  v_amount := 100;
  pkg_charging.prc_record_payment(v_invoice, 'CASH', NULL, 'Y', v_amount);
  SELECT status INTO v_text FROM invoice WHERE invoice_id = v_invoice;
  prc_log_test('pkg_charging.prc_record_payment','EDGE','Part payment of an overdue invoice: still overdue','OVERDUE', v_text);

  pkg_charging.prc_reconcile_payments(fn_now, v_count);
  prc_log_test('pkg_charging.prc_reconcile_payments','NORMAL','All approved payments are reconciled', v_expected + 1, v_count);
  pkg_charging.prc_reconcile_payments(fn_now, v_count);
  prc_log_test('pkg_charging.prc_reconcile_payments','EDGE','Second run changes nothing','0', v_count);

  SELECT ticket_id INTO v_ticket FROM maintenance_ticket WHERE station_id = 632920 AND closed_at IS NULL;
  BEGIN
    pkg_charging.prc_close_ticket(v_ticket, -1); prc_log_test('pkg_charging.prc_close_ticket','INVALID','Employee does not exist','ORA-20101','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.prc_close_ticket','INVALID','Employee does not exist','ORA-20101', SQLERRM); END;
  pkg_charging.prc_close_ticket(v_ticket, NULL);
  SELECT status INTO v_text FROM station WHERE station_id = 632920;
  prc_log_test('pkg_charging.prc_close_ticket','NORMAL','Station goes back to work','AVAILABLE', v_text);
  BEGIN
    pkg_charging.prc_close_ticket(v_ticket, NULL); prc_log_test('pkg_charging.prc_close_ticket','EDGE','Ticket already closed','ORA-20012','no error');
  EXCEPTION WHEN OTHERS THEN prc_log_test('pkg_charging.prc_close_ticket','EDGE','Ticket already closed','ORA-20012', SQLERRM); END;
  ROLLBACK;
END;
/
EXEC prc_use_test_day(FALSE)
PROMPT Calling a PRIVATE subprogram from outside must fail (PLS-00302):
EXEC pkg_charging.prc_check_period(SYSDATE, SYSDATE + 1)
