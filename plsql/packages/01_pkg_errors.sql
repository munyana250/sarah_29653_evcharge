/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 01_pkg_errors.sql
   Purpose   : One list of the application error numbers, used by all PL/SQL code
   ========================================================== */
-- Named constants instead of numbers spread over the code. Oracle reserves -20000 to -20999 for applications.
CREATE OR REPLACE PACKAGE pkg_errors AS
  c_config_missing     CONSTANT PLS_INTEGER := -20001;
  c_no_tariff          CONSTANT PLS_INTEGER := -20002;
  c_session_not_found  CONSTANT PLS_INTEGER := -20003;
  c_station_not_ready  CONSTANT PLS_INTEGER := -20004;
  c_driver_not_allowed CONSTANT PLS_INTEGER := -20005;
  c_session_wrong_state CONSTANT PLS_INTEGER := -20006;
  c_invalid_energy     CONSTANT PLS_INTEGER := -20007;
  c_invoice_not_found  CONSTANT PLS_INTEGER := -20008;
  c_invalid_payment    CONSTANT PLS_INTEGER := -20009;
  c_already_invoiced   CONSTANT PLS_INTEGER := -20010;
  c_invalid_period     CONSTANT PLS_INTEGER := -20011;
  c_ticket_not_found   CONSTANT PLS_INTEGER := -20012;
  c_unexpected         CONSTANT PLS_INTEGER := -20099;
  c_day_not_allowed    CONSTANT PLS_INTEGER := -20100;   -- used by the Phase VI triggers
  c_invalid_input      CONSTANT PLS_INTEGER := -20101;

  -- Used in every WHEN OTHERS: our own clear messages pass through unchanged,
  -- any other Oracle error is wrapped with the name of the subprogram.
  PROCEDURE prc_raise_unexpected (p_where IN VARCHAR2);
END pkg_errors;
/
CREATE OR REPLACE PACKAGE BODY pkg_errors AS
  PROCEDURE prc_raise_unexpected (p_where IN VARCHAR2) IS
    v_code    PLS_INTEGER    := SQLCODE;
    v_message VARCHAR2(1800) := SUBSTR(SQLERRM, 1, 1800);
  BEGIN
    IF v_code BETWEEN -20999 AND -20000 THEN
      -- SQLERRM starts with 'ORA-20xxx: ', and Oracle adds it again, so we cut it off
      RAISE_APPLICATION_ERROR(v_code, REGEXP_SUBSTR(SUBSTR(v_message, 12), '^[^' || CHR(10) || ']*'));
    ELSE
      RAISE_APPLICATION_ERROR(c_unexpected, 'Unexpected problem in ' || p_where || '. Please tell the administrator. ' || v_message);
    END IF;
  END prc_raise_unexpected;
END pkg_errors;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
