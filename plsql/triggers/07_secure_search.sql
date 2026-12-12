/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 07_secure_search.sql
   Purpose   : Session search that builds SQL safely, with bind variables and a checked column name
   ========================================================== */
/* Dynamic SQL is needed because the user chooses the sort column, and a column name cannot be a bind variable.
   Protection: VALUES go in with USING (bind variables), so they are data and never become SQL.
               The COLUMN NAME must be in our own list, and DBMS_ASSERT checks that it is a simple name. */
CREATE OR REPLACE PROCEDURE prc_search_sessions (
  p_platform IN  platform.platform_name%TYPE,
  p_sort_by  IN  VARCHAR2,
  p_result   OUT SYS_REFCURSOR
)
IS
  v_column VARCHAR2(128);
  e_bad_column EXCEPTION;
BEGIN
  IF UPPER(p_sort_by) IN ('STARTED_AT', 'ENERGY_KWH', 'DURATION_HOURS', 'AMOUNT_RWF') THEN
    v_column := DBMS_ASSERT.SIMPLE_SQL_NAME(p_sort_by);
  ELSE
    RAISE e_bad_column;
  END IF;

  OPEN p_result FOR
    'SELECT session_id, driver_id, site_label, started_at, duration_hours, energy_kwh, amount_rwf
     FROM   vw_session_details WHERE platform_name = :platform
     ORDER  BY ' || v_column || ' DESC NULLS LAST FETCH FIRST 50 ROWS ONLY'
    USING p_platform;
EXCEPTION
  WHEN e_bad_column THEN
    RAISE_APPLICATION_ERROR(pkg_errors.c_invalid_input, 'Sort by STARTED_AT, ENERGY_KWH, DURATION_HOURS or AMOUNT_RWF only.');
  WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('prc_search_sessions');
END prc_search_sessions;
/

SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
