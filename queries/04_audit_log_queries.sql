/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 04_audit_log_queries.sql
   Purpose   : Read the audit log: who tried what, and what was refused
   ========================================================== */
COLUMN db_user FORMAT A12
COLUMN table_name FORMAT A18
COLUMN operation FORMAT A9
COLUMN result FORMAT A8
COLUMN logged FORMAT A16
COLUMN rule_day FORMAT A14
COLUMN message FORMAT A72 WORD_WRAPPED
PROMPT 1. The last 12 attempts
SELECT audit_id, db_user, TO_CHAR(logged_at,'YYYY-MM-DD HH24:MI') AS logged, TO_CHAR(rule_date,'YYYY-MM-DD DY','NLS_DATE_LANGUAGE=ENGLISH') AS rule_day,
       table_name, operation, result, message
FROM   audit_log ORDER BY audit_id DESC FETCH FIRST 12 ROWS ONLY;
PROMPT 2. Allowed and denied, per user and table
SELECT db_user, table_name, SUM(CASE result WHEN 'ALLOWED' THEN 1 ELSE 0 END) AS allowed, SUM(CASE result WHEN 'DENIED' THEN 1 ELSE 0 END) AS denied
FROM   audit_log GROUP BY db_user, table_name ORDER BY denied DESC, allowed DESC;
PROMPT 3. Who switched the test date on or off?
SELECT db_user, TO_CHAR(logged_at,'YYYY-MM-DD HH24:MI:SS') AS logged_at, message FROM audit_log WHERE operation = 'CONFIG' ORDER BY audit_id DESC FETCH FIRST 5 ROWS ONLY;
PROMPT 4. Holidays of the upcoming month
COLUMN holiday_name FORMAT A30
SELECT holiday_date, day_name, holiday_name, is_confirmed FROM vw_upcoming_holidays;
