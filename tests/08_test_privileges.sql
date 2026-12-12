/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 08_test_privileges.sql
   Purpose   : Run as evc_clerk: what an employee can and cannot do
   ========================================================== */
-- Run as the clerk:  scripts/run_sql.sh -u clerk tests/08_test_privileges.sql
PROMPT 1. Allowed: read a report view
SELECT COUNT(*) AS stations FROM sarah_admin.vw_station_status;
PROMPT 2. Blocked: read the base table
SELECT COUNT(*) FROM sarah_admin.payment;
PROMPT 3. Blocked: change a table directly
UPDATE sarah_admin.tariff SET price_per_kwh_rwf = 1;
PROMPT 4. Blocked: switch the test date, which would avoid the day rule
EXEC sarah_admin.prc_set_test_date(DATE '2026-12-19')
PROMPT 5. Blocked: read the audit log
SELECT COUNT(*) FROM sarah_admin.audit_log;
PROMPT 6. Through the package: the procedure runs, but the day rule still decides
SELECT sarah_admin.fn_business_date AS rule_date, sarah_admin.fn_check_day AS decision FROM dual;
DECLARE
  v_rows PLS_INTEGER;
BEGIN
  sarah_admin.pkg_charging.prc_mark_overdue(NULL, v_rows);
  DBMS_OUTPUT.PUT_LINE('Accepted, invoices marked: ' || v_rows);
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/
