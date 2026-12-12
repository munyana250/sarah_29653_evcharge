/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 01_trace_single_session.sql
   Purpose   : Transaction A: one driver starts, ends and pays one session, with SQL Trace on
   ========================================================== */
EXEC prc_set_test_date(DATE '2026-12-19')
ALTER SESSION SET tracefile_identifier = 'evc_single';      -- puts our name in the trace file name
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)
DECLARE
  v_session NUMBER; v_cost NUMBER; v_invoice NUMBER; v_amount NUMBER;
BEGIN
  prc_start_session(30828105, 632920, v_session);
  prc_end_session(v_session, 12, NULL, v_cost, v_invoice);
  v_amount := v_cost;
  prc_record_payment(v_invoice, 'MOMO', 'TRACE-1', 'Y', v_amount);
END;
/
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
ROLLBACK;
EXEC prc_set_test_date(NULL)
COLUMN value FORMAT A100
SELECT value FROM v$diag_info WHERE name = 'Default Trace File';
