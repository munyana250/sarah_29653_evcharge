/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 06_fn_invoice_balance.sql
   Purpose   : CALCULATION: amount still to pay on an invoice
   ========================================================== */
-- Called by: prc_record_payment and the tests. The balance is calculated, never stored, so it cannot become wrong.
CREATE OR REPLACE FUNCTION fn_invoice_balance (
  p_invoice_id IN invoice.invoice_id%TYPE
) RETURN invoice.amount_rwf%TYPE
IS
  v_amount invoice.amount_rwf%TYPE;
  v_paid   invoice.amount_rwf%TYPE;
BEGIN
  SELECT amount_rwf INTO v_amount FROM invoice WHERE invoice_id = p_invoice_id;
  -- FAILED attempts are not money received. NVL: SUM of no rows is NULL, and we need 0.
  SELECT NVL(SUM(amount_rwf), 0) INTO v_paid
  FROM   payment WHERE invoice_id = p_invoice_id AND status IN ('APPROVED', 'RECONCILED');
  RETURN v_amount - v_paid;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_errors.c_invoice_not_found, 'Invoice ' || p_invoice_id || ' does not exist.');
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('fn_invoice_balance');
END fn_invoice_balance;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
