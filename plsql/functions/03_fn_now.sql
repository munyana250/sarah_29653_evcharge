/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 03_fn_now.sql
   Purpose   : HELPER: current date and time in Rwanda
   ========================================================== */
-- The server clock runs in UTC, two hours behind Kigali. Without this, a session started at
-- 00:30 in Kigali would be saved on the previous day.
CREATE OR REPLACE FUNCTION fn_now RETURN DATE
IS
  v_zone app_config.config_value%TYPE := fn_config_value('BUSINESS_TZ');
BEGIN
  RETURN CAST(SYSTIMESTAMP AT TIME ZONE v_zone AS DATE);
EXCEPTION
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('fn_now');
END fn_now;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
