/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 10_test_self_service.sql
   Purpose   : Run as evc_channel: a driver charges and pays on a weekday
   ========================================================== */
-- Set a weekday first, as sarah_admin:  EXEC prc_set_test_date(DATE '2026-12-16')
DECLARE
  v_session NUMBER; v_cost NUMBER; v_invoice NUMBER; v_amount NUMBER;
BEGIN
  sarah_admin.prc_start_session(30828105, 632920, v_session);
  sarah_admin.prc_end_session(v_session, 12.5, NULL, v_cost, v_invoice);
  DBMS_OUTPUT.PUT_LINE('Session closed. Cost: ' || v_cost || ' RWF');
  v_amount := v_cost;
  sarah_admin.prc_record_payment(v_invoice, 'MOMO', 'SELF-TEST-1', 'Y', v_amount);
  DBMS_OUTPUT.PUT_LINE('Paid. Balance: ' || v_amount || ' RWF');
  ROLLBACK;
END;
/
PROMPT The channel account still cannot read tables or run back-office work (both must fail)
SELECT COUNT(*) FROM sarah_admin.invoice;
DECLARE v_rows PLS_INTEGER; BEGIN sarah_admin.pkg_charging.prc_mark_overdue(NULL, v_rows); END;
/
