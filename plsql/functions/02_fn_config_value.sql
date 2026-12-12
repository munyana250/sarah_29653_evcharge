/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_fn_config_value.sql
   Purpose   : LOOKUP: read one setting from app_config
   ========================================================== */
-- Called by: every subprogram that needs a value which may change (exchange rate, peak hours...)
CREATE OR REPLACE FUNCTION fn_config_value (
  p_key IN app_config.config_key%TYPE
) RETURN app_config.config_value%TYPE
IS
  v_value app_config.config_value%TYPE;
BEGIN
  SELECT config_value INTO v_value FROM app_config WHERE config_key = UPPER(p_key);
  RETURN v_value;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_errors.c_config_missing, 'Setting "' || p_key || '" is missing in APP_CONFIG.');
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('fn_config_value');
END fn_config_value;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
