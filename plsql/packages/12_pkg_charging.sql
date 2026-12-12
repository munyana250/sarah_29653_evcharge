/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 12_pkg_charging.sql
   Purpose   : The package used by staff: one door to all charging and billing operations
   ========================================================== */
-- SPECIFICATION = what other users can see and call.
CREATE OR REPLACE PACKAGE pkg_charging AS
  -- Daily operations. They call the standalone procedures, so each rule is written only once.
  -- Staff get EXECUTE on this package only, and never on the tables.
  PROCEDURE prc_start_session (p_driver_id IN driver.driver_id%TYPE, p_station_id IN station.station_id%TYPE,
                               p_session_id OUT charging_session.session_id%TYPE);
  PROCEDURE prc_end_session (p_session_id IN charging_session.session_id%TYPE, p_energy_kwh IN charging_session.energy_kwh%TYPE,
                             p_fault_note IN maintenance_ticket.fault_description%TYPE,
                             p_cost_rwf OUT invoice.amount_rwf%TYPE, p_invoice_id OUT invoice.invoice_id%TYPE);
  PROCEDURE prc_record_payment (p_invoice_id IN invoice.invoice_id%TYPE, p_method IN payment.method%TYPE,
                                p_provider_ref IN payment.provider_ref%TYPE, p_is_approved IN VARCHAR2,
                                p_amount_rwf IN OUT NUMBER);

  -- Back office
  PROCEDURE prc_run_billing (p_from IN DATE, p_to IN DATE, p_invoices OUT PLS_INTEGER, p_total_rwf OUT NUMBER);
  PROCEDURE prc_mark_overdue (p_as_of IN DATE, p_rows OUT PLS_INTEGER);
  PROCEDURE prc_reconcile_payments (p_up_to IN DATE, p_rows OUT PLS_INTEGER);
  PROCEDURE prc_close_ticket (p_ticket_id IN maintenance_ticket.ticket_id%TYPE, p_employee_id IN employee.employee_id%TYPE);
  FUNCTION  fn_driver_balance (p_driver_id IN driver.driver_id%TYPE) RETURN NUMBER;
END pkg_charging;
/
-- BODY = how it works. Names that are only here are PRIVATE.
CREATE OR REPLACE PACKAGE BODY pkg_charging AS
  c_batch_size CONSTANT PLS_INTEGER := 100;           -- rows read at a time: fast, with little memory

  -- EXPLICIT CURSOR: closed sessions of a period that have no invoice yet
  CURSOR cur_unbilled (p_from DATE, p_to DATE) IS
    SELECT s.session_id, s.started_at, s.ended_at, s.source_amount_usd, fn_session_cost(s.session_id) AS cost_rwf
    FROM   charging_session s
    WHERE  s.status = 'CLOSED' AND s.ended_at >= p_from AND s.ended_at < p_to
    AND    (s.source_amount_usd IS NULL OR s.source_amount_usd > 0)
    AND    NOT EXISTS (SELECT 1 FROM invoice i WHERE i.session_id = s.session_id);
  TYPE t_unbilled IS TABLE OF cur_unbilled%ROWTYPE;

  -- ---------- PRIVATE subprograms ----------
  PROCEDURE prc_check_period (p_from IN DATE, p_to IN DATE) IS
    e_invalid_period EXCEPTION;
  BEGIN
    IF p_from IS NULL OR p_to IS NULL OR p_from >= p_to THEN
      RAISE e_invalid_period;
    END IF;
  EXCEPTION
    WHEN e_invalid_period THEN
      RAISE_APPLICATION_ERROR(pkg_errors.c_invalid_period, 'The start date must be before the end date.');
  END prc_check_period;

  -- Saves one batch with FORALL: the whole batch goes to the SQL engine in one trip.
  PROCEDURE prc_save_batch (p_batch IN OUT NOCOPY t_unbilled, p_invoices IN OUT PLS_INTEGER, p_total IN OUT NUMBER) IS
    TYPE t_numbers IS TABLE OF NUMBER;
    TYPE t_dates   IS TABLE OF DATE;
    v_tariff t_numbers := t_numbers();
    v_rate   t_numbers := t_numbers();
    v_issued t_dates   := t_dates();
    v_ids    t_numbers;
    TYPE t_flags IS TABLE OF PLS_INTEGER INDEX BY PLS_INTEGER;
    v_paid   t_flags;                                 -- holds only the positions of sessions already paid
    v_usd_rate CONSTANT NUMBER      := TO_NUMBER(fn_config_value('USD_TO_RWF'));
    v_due_days CONSTANT PLS_INTEGER := TO_NUMBER(fn_config_value('INVOICE_DUE_DAYS'));
  BEGIN
    v_tariff.EXTEND(p_batch.COUNT); v_rate.EXTEND(p_batch.COUNT); v_issued.EXTEND(p_batch.COUNT);
    FOR i IN 1 .. p_batch.COUNT LOOP
      IF p_batch(i).source_amount_usd IS NOT NULL THEN
        v_rate(i) := v_usd_rate;  v_issued(i) := p_batch(i).ended_at;        -- dataset: billed when it ended
        v_paid(i) := 1;
      ELSE
        v_tariff(i) := fn_active_tariff(p_batch(i).started_at);  v_issued(i) := fn_now;
      END IF;
      p_total := p_total + p_batch(i).cost_rwf;
    END LOOP;

    FORALL i IN 1 .. p_batch.COUNT
      INSERT INTO invoice (session_id, tariff_id, usd_rate, amount_rwf, issued_at, due_date, status)
      VALUES (p_batch(i).session_id, v_tariff(i), v_rate(i), p_batch(i).cost_rwf, v_issued(i), v_issued(i) + v_due_days,
              CASE WHEN v_rate(i) IS NULL THEN 'UNPAID' ELSE 'PAID' END)
      RETURNING invoice_id BULK COLLECT INTO v_ids;
    p_invoices := p_invoices + SQL%ROWCOUNT;

    -- In the dataset, "dollars" is the amount the driver really PAID, so the payment is recorded too.
    -- INDICES OF skips the positions that are not in v_paid.
    FORALL i IN INDICES OF v_paid
      INSERT INTO payment (invoice_id, amount_rwf, paid_at, method, status)
      VALUES (v_ids(i), p_batch(i).cost_rwf, v_issued(i), 'SOURCE', 'APPROVED');
  EXCEPTION
    WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('pkg_charging.prc_save_batch');
  END prc_save_batch;

  -- ---------- PUBLIC: daily operations ----------
  PROCEDURE prc_start_session (p_driver_id IN driver.driver_id%TYPE, p_station_id IN station.station_id%TYPE,
                               p_session_id OUT charging_session.session_id%TYPE) IS
  BEGIN
    sarah_admin.prc_start_session(p_driver_id, p_station_id, p_session_id);
  EXCEPTION
    WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('pkg_charging.prc_start_session');   -- clear messages pass through unchanged
  END prc_start_session;

  PROCEDURE prc_end_session (p_session_id IN charging_session.session_id%TYPE, p_energy_kwh IN charging_session.energy_kwh%TYPE,
                             p_fault_note IN maintenance_ticket.fault_description%TYPE,
                             p_cost_rwf OUT invoice.amount_rwf%TYPE, p_invoice_id OUT invoice.invoice_id%TYPE) IS
  BEGIN
    sarah_admin.prc_end_session(p_session_id, p_energy_kwh, p_fault_note, p_cost_rwf, p_invoice_id);
  EXCEPTION
    WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('pkg_charging.prc_end_session');   -- clear messages pass through unchanged
  END prc_end_session;

  PROCEDURE prc_record_payment (p_invoice_id IN invoice.invoice_id%TYPE, p_method IN payment.method%TYPE,
                                p_provider_ref IN payment.provider_ref%TYPE, p_is_approved IN VARCHAR2,
                                p_amount_rwf IN OUT NUMBER) IS
  BEGIN
    sarah_admin.prc_record_payment(p_invoice_id, p_method, p_provider_ref, p_is_approved, p_amount_rwf);
  EXCEPTION
    WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('pkg_charging.prc_record_payment');   -- clear messages pass through unchanged
  END prc_record_payment;

  -- ---------- PUBLIC: back office ----------
  PROCEDURE prc_run_billing (p_from IN DATE, p_to IN DATE, p_invoices OUT PLS_INTEGER, p_total_rwf OUT NUMBER) IS
    v_batch t_unbilled;
  BEGIN
    SAVEPOINT sp_run_billing;
    p_invoices := 0;  p_total_rwf := 0;
    prc_check_period(p_from, p_to);

    OPEN cur_unbilled(p_from, p_to);
    LOOP
      FETCH cur_unbilled BULK COLLECT INTO v_batch LIMIT c_batch_size;
      EXIT WHEN v_batch.COUNT = 0;                    -- not %NOTFOUND: that would skip the last, smaller batch
      prc_save_batch(v_batch, p_invoices, p_total_rwf);
    END LOOP;
    CLOSE cur_unbilled;
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_unbilled%ISOPEN THEN CLOSE cur_unbilled; END IF;
      ROLLBACK TO sp_run_billing;                     -- all invoices of the run, or none
      pkg_errors.prc_raise_unexpected('pkg_charging.prc_run_billing');
  END prc_run_billing;

  PROCEDURE prc_mark_overdue (p_as_of IN DATE, p_rows OUT PLS_INTEGER) IS
  BEGIN
    UPDATE invoice SET status = 'OVERDUE'
    WHERE  status IN ('UNPAID', 'PARTIALLY_PAID') AND due_date < NVL(p_as_of, fn_now);
    p_rows := SQL%ROWCOUNT;
  EXCEPTION
    WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('pkg_charging.prc_mark_overdue');
  END prc_mark_overdue;

  PROCEDURE prc_reconcile_payments (p_up_to IN DATE, p_rows OUT PLS_INTEGER) IS
  BEGIN
    UPDATE payment SET status = 'RECONCILED' WHERE status = 'APPROVED' AND paid_at <= NVL(p_up_to, fn_now);
    p_rows := SQL%ROWCOUNT;
  EXCEPTION
    WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('pkg_charging.prc_reconcile_payments');
  END prc_reconcile_payments;

  PROCEDURE prc_close_ticket (p_ticket_id IN maintenance_ticket.ticket_id%TYPE, p_employee_id IN employee.employee_id%TYPE) IS
    v_station_id station.station_id%TYPE;
    v_still_open PLS_INTEGER;
    e_parent_missing EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_parent_missing, -2291);   -- gives Oracle's foreign key error a name
  BEGIN
    SAVEPOINT sp_close_ticket;
    UPDATE maintenance_ticket SET closed_at = fn_now, employee_id = p_employee_id
    WHERE  ticket_id = p_ticket_id AND closed_at IS NULL
    RETURNING station_id INTO v_station_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE NO_DATA_FOUND;                            -- an UPDATE of 0 rows does not raise it by itself
    END IF;
    -- The station goes back to work only when its last ticket is closed.
    SELECT COUNT(*) INTO v_still_open FROM maintenance_ticket WHERE station_id = v_station_id AND closed_at IS NULL;
    IF v_still_open = 0 THEN
      UPDATE station SET status = 'AVAILABLE' WHERE station_id = v_station_id AND status = 'OUT_OF_SERVICE';
    END IF;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK TO sp_close_ticket;
      RAISE_APPLICATION_ERROR(pkg_errors.c_ticket_not_found, 'Ticket ' || p_ticket_id || ' does not exist or is already closed.');
    WHEN e_parent_missing THEN
      ROLLBACK TO sp_close_ticket;
      RAISE_APPLICATION_ERROR(pkg_errors.c_invalid_input, 'Employee ' || p_employee_id || ' does not exist.');
    WHEN OTHERS THEN
      ROLLBACK TO sp_close_ticket;
      pkg_errors.prc_raise_unexpected('pkg_charging.prc_close_ticket');
  END prc_close_ticket;

  FUNCTION fn_driver_balance (p_driver_id IN driver.driver_id%TYPE) RETURN NUMBER IS
    v_exists  driver.driver_id%TYPE;
    v_balance NUMBER;
  BEGIN
    SELECT driver_id INTO v_exists FROM driver WHERE driver_id = p_driver_id;
    SELECT NVL(SUM(balance_rwf), 0) INTO v_balance FROM vw_invoice_balance WHERE driver_id = p_driver_id;
    RETURN v_balance;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(pkg_errors.c_driver_not_allowed, 'Driver ' || p_driver_id || ' is not registered.');
    WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('pkg_charging.fn_driver_balance');
  END fn_driver_balance;
END pkg_charging;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
