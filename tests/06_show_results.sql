/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 06_show_results.sql
   Purpose   : Show the expected-against-actual table of all recorded tests
   ========================================================== */
SET LINESIZE 235 PAGESIZE 200
COLUMN subprogram FORMAT A37
COLUMN category FORMAT A9
COLUMN description FORMAT A56
COLUMN expected FORMAT A34
COLUMN actual FORMAT A72 TRUNCATE
COLUMN outcome FORMAT A7
COLUMN test_id FORMAT 999999
SELECT test_id, subprogram, category, description, expected, actual, outcome FROM test_result ORDER BY test_id;
SELECT outcome, COUNT(*) AS tests FROM test_result GROUP BY outcome;

PROMPT Tests per script part. A script that stops early would show fewer tests here (expected: 21, 21, 16, 22)
SELECT CASE WHEN subprogram LIKE 'pkg_charging%' THEN '3 package'
            WHEN category = 'ROLLBACK' AND subprogram = 'prc_end_session' THEN '3 package'
            WHEN subprogram IN ('prc_start_session','prc_end_session','prc_generate_invoice','prc_record_payment') THEN '2 procedures'
            WHEN subprogram IN ('fn_config_value','fn_now','fn_active_tariff','fn_session_cost','fn_is_station_available','fn_invoice_balance') THEN '1 functions'
            ELSE '4 rule, audit and security' END AS part, COUNT(*) AS tests
FROM   test_result GROUP BY CASE WHEN subprogram LIKE 'pkg_charging%' THEN '3 package'
            WHEN category = 'ROLLBACK' AND subprogram = 'prc_end_session' THEN '3 package'
            WHEN subprogram IN ('prc_start_session','prc_end_session','prc_generate_invoice','prc_record_payment') THEN '2 procedures'
            WHEN subprogram IN ('fn_config_value','fn_now','fn_active_tariff','fn_session_cost','fn_is_station_available','fn_invoice_balance') THEN '1 functions'
            ELSE '4 rule, audit and security' END ORDER BY part;
