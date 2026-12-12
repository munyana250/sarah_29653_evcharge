/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 05_fn_session_cost.sql
   Purpose   : CALCULATION: cost of one closed session in whole RWF
   ========================================================== */
-- Called by: prc_generate_invoice, and the billing cursor in pkg_charging.
-- Two cases:
--   dataset session: the driver paid a known USD amount, so we convert it to RWF
--   our own session: energy x price of the tariff that was active when charging started
CREATE OR REPLACE FUNCTION fn_session_cost (
  p_session_id IN charging_session.session_id%TYPE
) RETURN invoice.amount_rwf%TYPE
IS
  v_session charging_session%ROWTYPE;
  v_price   tariff.price_per_kwh_rwf%TYPE;
  e_still_open EXCEPTION;
BEGIN
  SELECT * INTO v_session FROM charging_session WHERE session_id = p_session_id;
  IF v_session.status <> 'CLOSED' THEN
    RAISE e_still_open;
  END IF;

  IF v_session.source_amount_usd IS NOT NULL THEN
    RETURN ROUND(v_session.source_amount_usd * TO_NUMBER(fn_config_value('USD_TO_RWF')));
  END IF;

  SELECT price_per_kwh_rwf INTO v_price FROM tariff WHERE tariff_id = fn_active_tariff(v_session.started_at);
  RETURN ROUND(v_session.energy_kwh * v_price);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_errors.c_session_not_found, 'Session ' || p_session_id || ' does not exist.');
  WHEN e_still_open THEN
    RAISE_APPLICATION_ERROR(pkg_errors.c_session_wrong_state, 'Session ' || p_session_id || ' is still open, so it has no cost yet.');
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('fn_session_cost');
END fn_session_cost;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
