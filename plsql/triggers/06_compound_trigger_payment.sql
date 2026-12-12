/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 06_compound_trigger_payment.sql
   Purpose   : Compound trigger on PAYMENT: day rule, row count and no overpayment
   ========================================================== */
/* Why compound? We need three moments of ONE statement, and they must share variables:
     BEFORE STATEMENT : is today allowed?
     AFTER EACH ROW   : remember which invoices were touched, and count the rows
     AFTER STATEMENT  : check that no invoice is overpaid, then write one audit row with the row count
   A simple row trigger cannot do the overpayment check: it would read PAYMENT while PAYMENT is changing, and
   Oracle stops that with ORA-04091 (mutating table). After the statement, reading the table is allowed. */
CREATE OR REPLACE TRIGGER trg_payment_compound
FOR INSERT OR UPDATE OR DELETE ON payment
COMPOUND TRIGGER
  TYPE t_invoices IS TABLE OF BOOLEAN INDEX BY PLS_INTEGER;
  v_invoices  t_invoices;                             -- the invoice number is the index, so no duplicates
  v_rows      PLS_INTEGER := 0;
  v_operation audit_log.operation%TYPE;

  BEFORE STATEMENT IS
  BEGIN
    v_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    prc_enforce_day_rule('PAYMENT', v_operation, p_log_allowed => FALSE);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    v_rows := v_rows + 1;
    v_invoices(COALESCE(:NEW.invoice_id, :OLD.invoice_id)) := TRUE;   -- :NEW is empty in a DELETE
  END AFTER EACH ROW;

  AFTER STATEMENT IS
    v_id invoice.invoice_id%TYPE := v_invoices.FIRST;
  BEGIN
    WHILE v_id IS NOT NULL LOOP
      IF fn_invoice_balance(v_id) < 0 THEN
        prc_log_audit('PAYMENT', v_operation, 'DENIED', v_rows, 'Invoice ' || v_id || ' would be overpaid');
        RAISE_APPLICATION_ERROR(pkg_errors.c_invalid_payment, 'Invoice ' || v_id || ' would be overpaid.');
      END IF;
      v_id := v_invoices.NEXT(v_id);
    END LOOP;
    prc_log_audit('PAYMENT', v_operation, 'ALLOWED', v_rows);
  END AFTER STATEMENT;
END trg_payment_compound;
/

SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
COLUMN trigger_name FORMAT A32
COLUMN table_name FORMAT A20
COLUMN triggering_event FORMAT A28
SELECT trigger_name, trigger_type, triggering_event, table_name, status FROM user_triggers ORDER BY table_name;
