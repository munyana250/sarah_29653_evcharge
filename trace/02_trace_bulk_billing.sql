/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_trace_bulk_billing.sql
   Purpose   : Transaction B: bulk billing of 379 sessions, with SQL Trace on
   ========================================================== */
EXEC prc_set_test_date(DATE '2026-12-19')
DELETE FROM payment;                                         -- empty the invoices first (not traced, rolled back later)
DELETE FROM invoice;
ALTER SESSION SET tracefile_identifier = 'evc_bulk';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)
DECLARE
  v_invoices PLS_INTEGER; v_total NUMBER;
BEGIN
  pkg_charging.prc_run_billing(DATE '2014-11-01', DATE '2015-11-01', v_invoices, v_total);
  DBMS_OUTPUT.PUT_LINE('Invoices: ' || v_invoices);
END;
/
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
ROLLBACK;
EXEC prc_set_test_date(NULL)
COLUMN value FORMAT A100
SELECT value FROM v$diag_info WHERE name = 'Default Trace File';
