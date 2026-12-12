/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 04_fn_active_tariff.sql
   Purpose   : LOOKUP: find the tariff that applies at a given moment
   ========================================================== */
-- Called by: fn_session_cost and prc_generate_invoice
CREATE OR REPLACE FUNCTION fn_active_tariff (
  p_at IN DATE
) RETURN tariff.tariff_id%TYPE
IS
  v_tariff_id tariff.tariff_id%TYPE;
  v_band      tariff.band%TYPE;
  v_hour      PLS_INTEGER := TO_NUMBER(TO_CHAR(p_at, 'HH24'));
BEGIN
  -- Example: start 17, end 23 means PEAK from 17:00 to 22:59
  v_band := CASE WHEN v_hour >= TO_NUMBER(fn_config_value('PEAK_START_HOUR'))
                  AND v_hour <  TO_NUMBER(fn_config_value('PEAK_END_HOUR')) THEN 'PEAK' ELSE 'OFF_PEAK' END;

  -- The newest tariff wins if two periods touch. effective_to is not included in the period.
  SELECT tariff_id INTO v_tariff_id
  FROM   tariff
  WHERE  band = v_band AND effective_from <= p_at AND (effective_to IS NULL OR effective_to > p_at)
  ORDER  BY effective_from DESC FETCH FIRST 1 ROW ONLY;
  RETURN v_tariff_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_errors.c_no_tariff,
      'No ' || v_band || ' tariff is valid on ' || NVL(TO_CHAR(p_at, 'YYYY-MM-DD HH24:MI'), '(no date)') || '.');
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('fn_active_tariff');
END fn_active_tariff;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
