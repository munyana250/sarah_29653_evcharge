/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 08_roles_and_users.sql
   Purpose   : Create roles and users with only the privileges they need
   ========================================================== */
-- Run as sarah_admin:  @08_roles_and_users.sql <clerk_pwd> <channel_pwd> <analyst_pwd>
SET VERIFY OFF
-- IF NOT EXISTS: the script can run again while the web app is connected (Oracle cannot drop a connected user).

-- EMPLOYEE: changes data only through the package. No privilege on any table.
CREATE ROLE IF NOT EXISTS evc_employee_role;
GRANT CREATE SESSION TO evc_employee_role;
GRANT EXECUTE ON pkg_charging            TO evc_employee_role;
GRANT EXECUTE ON prc_search_sessions     TO evc_employee_role;
GRANT EXECUTE ON fn_business_date        TO evc_employee_role;
GRANT EXECUTE ON fn_check_day            TO evc_employee_role;
GRANT SELECT  ON vw_session_details      TO evc_employee_role;
GRANT SELECT  ON vw_invoice_balance      TO evc_employee_role;
GRANT SELECT  ON vw_station_status       TO evc_employee_role;
GRANT SELECT  ON vw_open_ticket          TO evc_employee_role;
GRANT SELECT  ON vw_monthly_site_summary TO evc_employee_role;
GRANT SELECT  ON vw_upcoming_holidays    TO evc_employee_role;

-- CHANNEL: the automatic account of stations and drivers. Three actions and nothing else.
CREATE ROLE IF NOT EXISTS evc_channel_role;
GRANT CREATE SESSION TO evc_channel_role;
GRANT EXECUTE ON prc_start_session  TO evc_channel_role;
GRANT EXECUTE ON prc_end_session    TO evc_channel_role;
GRANT EXECUTE ON prc_record_payment TO evc_channel_role;
GRANT SELECT  ON vw_station_status  TO evc_channel_role;

-- ANALYST: reads reports and the audit log. Cannot change anything.
CREATE ROLE IF NOT EXISTS evc_analyst_role;
GRANT CREATE SESSION TO evc_analyst_role;
GRANT SELECT ON vw_session_details      TO evc_analyst_role;
GRANT SELECT ON vw_monthly_site_summary TO evc_analyst_role;
GRANT SELECT ON vw_invoice_balance      TO evc_analyst_role;
GRANT SELECT ON vw_station_status       TO evc_analyst_role;
GRANT SELECT ON vw_upcoming_holidays    TO evc_analyst_role;
GRANT SELECT ON audit_log               TO evc_analyst_role;

CREATE USER IF NOT EXISTS evc_clerk   IDENTIFIED BY "&1" DEFAULT TABLESPACE evcharge_data TEMPORARY TABLESPACE evcharge_temp;
CREATE USER IF NOT EXISTS evc_channel IDENTIFIED BY "&2" DEFAULT TABLESPACE evcharge_data TEMPORARY TABLESPACE evcharge_temp;
CREATE USER IF NOT EXISTS evc_analyst IDENTIFIED BY "&3" DEFAULT TABLESPACE evcharge_data TEMPORARY TABLESPACE evcharge_temp;
-- If the users existed already, this sets their current passwords.
ALTER USER evc_clerk IDENTIFIED BY "&1";
ALTER USER evc_channel IDENTIFIED BY "&2";
ALTER USER evc_analyst IDENTIFIED BY "&3";
GRANT evc_employee_role TO evc_clerk;
GRANT evc_channel_role  TO evc_channel;
GRANT evc_analyst_role  TO evc_analyst;

PROMPT Who can do what
COLUMN role FORMAT A20
COLUMN table_name FORMAT A26
COLUMN privilege FORMAT A10
SELECT grantee AS role, table_name, privilege FROM user_tab_privs
WHERE  grantee LIKE 'EVC%' ORDER BY grantee, privilege, table_name;
