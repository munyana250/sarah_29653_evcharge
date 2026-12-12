/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 09_prc_start_session.sql
   Purpose   : Start a charging session: check driver and station, then open the session
   ========================================================== */
CREATE OR REPLACE PROCEDURE prc_start_session (
  p_driver_id  IN  driver.driver_id%TYPE,
  p_station_id IN  station.station_id%TYPE,
  p_session_id OUT charging_session.session_id%TYPE
)
IS
  v_driver_status driver.status%TYPE;
  v_site_id       station.site_id%TYPE;
  e_station_not_ready EXCEPTION;
  e_driver_suspended  EXCEPTION;
BEGIN
  SAVEPOINT sp_start_session;                         -- we can undo this procedure only

  -- FOR UPDATE locks the station row, so two drivers cannot take the same station at the same moment.
  BEGIN
    SELECT site_id INTO v_site_id FROM station WHERE station_id = p_station_id FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN RAISE e_station_not_ready;
  END;
  IF fn_is_station_available(p_station_id) = 'N' THEN
    RAISE e_station_not_ready;
  END IF;

  SELECT status INTO v_driver_status FROM driver WHERE driver_id = p_driver_id;
  IF v_driver_status <> 'ACTIVE' THEN
    RAISE e_driver_suspended;
  END IF;

  -- First visit of this driver to this site: remember the pair, with the distance still unknown.
  INSERT INTO driver_site (driver_id, site_id)
  SELECT p_driver_id, v_site_id FROM dual
  WHERE  NOT EXISTS (SELECT 1 FROM driver_site WHERE driver_id = p_driver_id AND site_id = v_site_id);

  INSERT INTO charging_session (driver_id, station_id, started_at, status)
  VALUES (p_driver_id, p_station_id, fn_now, 'OPEN')
  RETURNING session_id INTO p_session_id;

  UPDATE station SET status = 'IN_USE' WHERE station_id = p_station_id;
EXCEPTION
  WHEN e_station_not_ready THEN
    ROLLBACK TO sp_start_session;
    RAISE_APPLICATION_ERROR(pkg_errors.c_station_not_ready, 'Station ' || p_station_id || ' is not available. Please choose another station.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_start_session;
    RAISE_APPLICATION_ERROR(pkg_errors.c_driver_not_allowed, 'Driver ' || p_driver_id || ' is not registered.');
  WHEN e_driver_suspended THEN
    ROLLBACK TO sp_start_session;
    RAISE_APPLICATION_ERROR(pkg_errors.c_driver_not_allowed, 'Driver ' || p_driver_id || ' is suspended and cannot charge.');
  WHEN DUP_VAL_ON_INDEX THEN                          -- idx_session_open_driver
    ROLLBACK TO sp_start_session;
    RAISE_APPLICATION_ERROR(pkg_errors.c_driver_not_allowed, 'Driver ' || p_driver_id || ' already has an open session.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_start_session;
    pkg_errors.prc_raise_unexpected('prc_start_session');
END prc_start_session;
/

-- Proof that it compiled: both queries must return no rows
SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
