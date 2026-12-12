/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 04_test_transaction.sql
   Purpose   : Prove that a transaction which fails half-way leaves the data unchanged
   ========================================================== */
/* prc_end_session makes four changes: session, ticket, station, invoice. We make the LAST one fail,
   by ending the tariff, so no price exists. The first three changes were already made and must be undone. */
EXEC prc_use_test_day(TRUE)
SET SERVEROUTPUT ON
DECLARE
  v_session NUMBER; v_cost NUMBER; v_invoice NUMBER;
  v_before VARCHAR2(200); v_after VARCHAR2(200);

  FUNCTION fn_picture RETURN VARCHAR2 IS              -- the state of all four tables in one line
    v_text VARCHAR2(200);
  BEGIN
    SELECT 'session=' || s.status || ' station=' || t.status
           || ' tickets='  || (SELECT COUNT(*) FROM maintenance_ticket)
           || ' invoices=' || (SELECT COUNT(*) FROM invoice)
    INTO   v_text
    FROM   charging_session s JOIN station t ON t.station_id = s.station_id WHERE s.session_id = v_session;
    RETURN v_text;
  END fn_picture;
BEGIN
  prc_start_session(30828105, 632920, v_session);
  UPDATE tariff SET effective_to = effective_from + 1;         -- no tariff is valid today any more
  v_before := fn_picture;
  DBMS_OUTPUT.PUT_LINE('Before : ' || v_before);
  BEGIN
    prc_end_session(v_session, 10, 'Fault during charging', v_cost, v_invoice);
  EXCEPTION
    WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('Error  : ' || SQLERRM);
  END;
  v_after := fn_picture;
  DBMS_OUTPUT.PUT_LINE('After  : ' || v_after);
  prc_log_test('prc_end_session','ROLLBACK','Invoice step fails: session, ticket and station are undone', v_before, v_after);
  ROLLBACK;
END;
/
EXEC prc_use_test_day(FALSE)
