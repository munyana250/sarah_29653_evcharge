/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 09_test_sql_injection.sql
   Purpose   : Attack an unsafe function, then show the same attack failing on the safe code
   ========================================================== */
-- The unsafe function exists only during this test, and is dropped at the end.
CREATE OR REPLACE FUNCTION fn_count_sessions_unsafe (p_platform IN VARCHAR2) RETURN NUMBER IS
  v_count NUMBER;
BEGIN
  -- UNSAFE: the user's text becomes part of the SQL statement
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM vw_session_details WHERE platform_name = ''' || p_platform || '''' INTO v_count;
  RETURN v_count;
END;
/
CREATE OR REPLACE FUNCTION fn_count_sessions_safe (p_platform IN VARCHAR2) RETURN NUMBER IS
  v_count NUMBER;
BEGIN
  -- SAFE: :p is a bind variable. The text is compared as data and can never change the statement
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM vw_session_details WHERE platform_name = :p' INTO v_count USING p_platform;
  RETURN v_count;
END;
/
DECLARE
  c_attack CONSTANT VARCHAR2(40) := q'[web' OR '1'='1]';
  c_steal  CONSTANT VARCHAR2(200) := q'[x' MINUS SELECT 0 FROM dual UNION SELECT SUM(amount_rwf) FROM invoice WHERE '1'='1]';
  v_cursor SYS_REFCURSOR;
  v_session NUMBER; v_driver NUMBER; v_site VARCHAR2(100); v_start DATE; v_hours NUMBER; v_kwh NUMBER; v_rwf NUMBER;

  PROCEDURE show (p_text VARCHAR2) IS BEGIN DBMS_OUTPUT.PUT_LINE(p_text); END;
BEGIN
  show('Normal input "web"');
  show('  unsafe: ' || fn_count_sessions_unsafe('web') || '   safe: ' || fn_count_sessions_safe('web'));
  show('Attack input: ' || c_attack);
  show('  unsafe: ' || fn_count_sessions_unsafe(c_attack) || '   <- returns ALL sessions: the attack worked');
  show('  safe:   ' || fn_count_sessions_safe(c_attack)   || '      <- no platform has this strange name: the attack failed');
  prc_log_test('fn_count_sessions_safe','INVALID','Injection in a value: OR 1=1','0', fn_count_sessions_safe(c_attack));
  show('Attack that reads another table: ' || c_steal);
  show('  unsafe: ' || fn_count_sessions_unsafe(c_steal) || '   <- this is the total of all invoices: secret data was stolen');
  show('  safe:   ' || fn_count_sessions_safe(c_steal));
  prc_log_test('fn_count_sessions_safe','INVALID','Injection that reads another table','0', fn_count_sessions_safe(c_steal));

  show('Attack on the sort column of the real procedure prc_search_sessions');
  BEGIN
    prc_search_sessions('ios', '(SELECT MAX(db_username) FROM employee)', v_cursor);
    prc_log_test('prc_search_sessions','INVALID','Injection in the column name','ORA-20101','no error');
  EXCEPTION WHEN OTHERS THEN
    show('  ' || SQLERRM);
    prc_log_test('prc_search_sessions','INVALID','Injection in the column name','ORA-20101', SQLERRM);
  END;
  prc_search_sessions(c_attack, 'ENERGY_KWH', v_cursor);
  FETCH v_cursor INTO v_session, v_driver, v_site, v_start, v_hours, v_kwh, v_rwf;
  prc_log_test('prc_search_sessions','INVALID','Injection in the platform value','no rows', CASE WHEN v_cursor%NOTFOUND THEN 'no rows' ELSE 'rows returned' END);
  CLOSE v_cursor;
  prc_search_sessions('web', 'ENERGY_KWH', v_cursor);
  FETCH v_cursor INTO v_session, v_driver, v_site, v_start, v_hours, v_kwh, v_rwf;
  prc_log_test('prc_search_sessions','NORMAL','Real search still works','rows returned', CASE WHEN v_cursor%FOUND THEN 'rows returned' ELSE 'no rows' END);
  CLOSE v_cursor;
END;
/
DROP FUNCTION fn_count_sessions_unsafe;
DROP FUNCTION fn_count_sessions_safe;
