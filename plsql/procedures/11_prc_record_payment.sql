/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 11_prc_record_payment.sql
   Purpose   : Record a payment attempt and update the invoice
   ========================================================== */
-- p_amount_rwf is IN OUT: it goes in as the amount offered, and comes back as the balance still to pay.
-- It is the only parameter NOT anchored with %TYPE, on purpose: the column is NUMBER(12), so an anchored parameter
-- would turn 10.5 into 11 before our check could refuse it. A test found this mistake.
CREATE OR REPLACE PROCEDURE prc_record_payment (
  p_invoice_id   IN     invoice.invoice_id%TYPE,
  p_method       IN     payment.method%TYPE,
  p_provider_ref IN     payment.provider_ref%TYPE,
  p_is_approved  IN     VARCHAR2,                     -- Y or N: the answer of the payment provider
  p_amount_rwf   IN OUT NUMBER
)
IS
  v_offered payment.amount_rwf%TYPE;
  v_balance invoice.amount_rwf%TYPE;
  v_status  invoice.status%TYPE;
  v_problem VARCHAR2(200);
  e_invalid_payment EXCEPTION;
BEGIN
  SAVEPOINT sp_record_payment;

  -- Lock the invoice, so two payments at the same time cannot both use the old balance.
  SELECT status INTO v_status FROM invoice WHERE invoice_id = p_invoice_id FOR UPDATE;
  v_balance := fn_invoice_balance(p_invoice_id);

  v_problem := CASE
    WHEN p_method IS NULL OR p_method NOT IN ('MOMO', 'CARD', 'CASH') THEN 'Payment method must be MOMO, CARD or CASH.'
    WHEN p_is_approved IS NULL OR p_is_approved NOT IN ('Y', 'N')     THEN 'Approval must be Y or N.'
    WHEN p_amount_rwf IS NULL OR p_amount_rwf <= 0                    THEN 'The amount must be more than 0 RWF.'
    WHEN p_amount_rwf <> TRUNC(p_amount_rwf)                          THEN 'The amount must be in whole RWF.'
    WHEN v_balance = 0                                                THEN 'Invoice ' || p_invoice_id || ' is already fully paid.'
    WHEN p_amount_rwf > v_balance                                     THEN 'The amount is more than the balance of ' || v_balance || ' RWF.'
  END;
  IF v_problem IS NOT NULL THEN
    RAISE e_invalid_payment;
  END IF;
  v_offered := p_amount_rwf;

  INSERT INTO payment (invoice_id, amount_rwf, paid_at, method, provider_ref, status)
  VALUES (p_invoice_id, v_offered, fn_now, p_method, p_provider_ref,
          CASE p_is_approved WHEN 'Y' THEN 'APPROVED' ELSE 'FAILED' END);

  IF p_is_approved = 'Y' THEN
    v_balance := v_balance - v_offered;
    UPDATE invoice
    SET    status = CASE WHEN v_balance = 0       THEN 'PAID'
                         WHEN v_status = 'OVERDUE' THEN 'OVERDUE'     -- a part payment does not cancel the delay
                         ELSE 'PARTIALLY_PAID' END
    WHERE  invoice_id = p_invoice_id;
  END IF;
  p_amount_rwf := v_balance;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(pkg_errors.c_invoice_not_found, 'Invoice ' || p_invoice_id || ' does not exist.');
  WHEN e_invalid_payment THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(pkg_errors.c_invalid_payment, v_problem);
  WHEN DUP_VAL_ON_INDEX THEN                          -- uq_payment_provider_ref
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(pkg_errors.c_invalid_payment, 'Transaction "' || p_provider_ref || '" was already recorded.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_record_payment;
    pkg_errors.prc_raise_unexpected('prc_record_payment');
END prc_record_payment;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
