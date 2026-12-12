/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 08_prc_generate_invoice.sql
   Purpose   : Create the invoice of one closed session
   ========================================================== */
-- IN: session. OUT: invoice number and amount. A free session gives no invoice (NULL) and amount 0.
-- No COMMIT: the caller decides when the whole transaction is finished.
CREATE OR REPLACE PROCEDURE prc_generate_invoice (
  p_session_id IN  charging_session.session_id%TYPE,
  p_invoice_id OUT invoice.invoice_id%TYPE,
  p_amount_rwf OUT invoice.amount_rwf%TYPE
)
IS
  v_session   charging_session%ROWTYPE;
  v_tariff_id invoice.tariff_id%TYPE;
  v_usd_rate  invoice.usd_rate%TYPE;
  v_issued_at invoice.issued_at%TYPE := fn_now;
BEGIN
  p_amount_rwf := fn_session_cost(p_session_id);      -- also checks that the session exists and is closed
  IF p_amount_rwf = 0 THEN
    RETURN;
  END IF;

  SELECT * INTO v_session FROM charging_session WHERE session_id = p_session_id;
  IF v_session.source_amount_usd IS NOT NULL THEN
    v_usd_rate := TO_NUMBER(fn_config_value('USD_TO_RWF'));
  ELSE
    v_tariff_id := fn_active_tariff(v_session.started_at);
  END IF;

  INSERT INTO invoice (session_id, tariff_id, usd_rate, amount_rwf, issued_at, due_date)
  VALUES (p_session_id, v_tariff_id, v_usd_rate, p_amount_rwf, v_issued_at,
          v_issued_at + TO_NUMBER(fn_config_value('INVOICE_DUE_DAYS')))
  RETURNING invoice_id INTO p_invoice_id;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN                          -- uq_invoice_session_id
    RAISE_APPLICATION_ERROR(pkg_errors.c_already_invoiced, 'Session ' || p_session_id || ' already has an invoice.');
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('prc_generate_invoice');
END prc_generate_invoice;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
