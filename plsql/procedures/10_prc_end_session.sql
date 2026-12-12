/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 10_prc_end_session.sql
   Purpose   : End a session: save the energy, free the station, report a fault, create the invoice
   ========================================================== */
-- All four changes succeed together or not at all.
CREATE OR REPLACE PROCEDURE prc_end_session (
  p_session_id IN  charging_session.session_id%TYPE,
  p_energy_kwh IN  charging_session.energy_kwh%TYPE,
  p_fault_note IN  maintenance_ticket.fault_description%TYPE,   -- NULL when there was no fault
  p_cost_rwf   OUT invoice.amount_rwf%TYPE,
  p_invoice_id OUT invoice.invoice_id%TYPE
)
IS
  v_session charging_session%ROWTYPE;
  v_max_kwh charging_session.energy_kwh%TYPE := TO_NUMBER(fn_config_value('MAX_SESSION_KWH'));
  e_not_open       EXCEPTION;
  e_invalid_energy EXCEPTION;
BEGIN
  SAVEPOINT sp_end_session;

  SELECT * INTO v_session FROM charging_session WHERE session_id = p_session_id FOR UPDATE;
  IF v_session.status <> 'OPEN' THEN
    RAISE e_not_open;
  END IF;
  IF p_energy_kwh IS NULL OR p_energy_kwh < 0 OR p_energy_kwh > v_max_kwh THEN
    RAISE e_invalid_energy;
  END IF;

  UPDATE charging_session
  SET    ended_at = fn_now, energy_kwh = p_energy_kwh, status = 'CLOSED'
  WHERE  session_id = p_session_id;

  IF p_fault_note IS NOT NULL THEN
    INSERT INTO maintenance_ticket (station_id, fault_description, opened_at)
    VALUES (v_session.station_id, p_fault_note, fn_now);
  END IF;

  UPDATE station
  SET    status = CASE WHEN p_fault_note IS NULL THEN 'AVAILABLE' ELSE 'OUT_OF_SERVICE' END
  WHERE  station_id = v_session.station_id;

  prc_generate_invoice(p_session_id, p_invoice_id, p_cost_rwf);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_end_session;
    RAISE_APPLICATION_ERROR(pkg_errors.c_session_not_found, 'Session ' || p_session_id || ' does not exist.');
  WHEN e_not_open THEN
    ROLLBACK TO sp_end_session;
    RAISE_APPLICATION_ERROR(pkg_errors.c_session_wrong_state, 'Session ' || p_session_id || ' is already closed.');
  WHEN e_invalid_energy THEN
    ROLLBACK TO sp_end_session;
    RAISE_APPLICATION_ERROR(pkg_errors.c_invalid_energy, 'Energy must be between 0 and ' || v_max_kwh || ' kWh.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_end_session;
    pkg_errors.prc_raise_unexpected('prc_end_session');
END prc_end_session;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
