/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 07_fn_is_station_available.sql
   Purpose   : VALIDATION: can a driver plug in at this station now?
   ========================================================== */
-- Called by: prc_start_session. Returns Y or N, so it can also be used in a SELECT.
CREATE OR REPLACE FUNCTION fn_is_station_available (
  p_station_id IN station.station_id%TYPE
) RETURN VARCHAR2
IS
  v_status station.status%TYPE;
BEGIN
  SELECT status INTO v_status FROM station WHERE station_id = p_station_id;
  RETURN CASE WHEN v_status = 'AVAILABLE' THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 'N';                       -- an unknown station is simply not available
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('fn_is_station_available');
END fn_is_station_available;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
