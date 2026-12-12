/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 06_show_results.sql
   Purpose   : Show the expected-against-actual table of all recorded tests
   ========================================================== */
SET LINESIZE 170 PAGESIZE 200
COLUMN subprogram FORMAT A35
COLUMN category FORMAT A9
COLUMN description FORMAT A51
COLUMN expected FORMAT A25
COLUMN actual FORMAT A30
COLUMN outcome FORMAT A7
COLUMN test_id FORMAT 999999
-- Long texts are cut so that every test fits on one line. PASS or FAIL is calculated from the full texts.
SELECT test_id, subprogram, category, SUBSTR(description, 1, 51) AS description, SUBSTR(expected, 1, 25) AS expected,
       SUBSTR(REPLACE(actual, CHR(10), ' '), 1, 30) AS actual, outcome FROM test_result ORDER BY test_id;
SELECT outcome, COUNT(*) AS tests FROM test_result GROUP BY outcome;

PROMPT Tests per script part. A script that stops early would show fewer tests here (expected: 23, 23, 26, 48)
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

PROMPT Every public subprogram has a normal, an edge and an invalid test (expected: no rows)
SELECT name AS not_fully_tested FROM (
  SELECT LOWER(CASE WHEN procedure_name IS NULL THEN object_name ELSE object_name || '.' || procedure_name END) AS name
  FROM   user_procedures
  WHERE  (object_type IN ('PROCEDURE','FUNCTION') OR (object_type = 'PACKAGE' AND procedure_name IS NOT NULL))
  AND    object_name NOT IN ('PRC_LOG_TEST', 'PRC_USE_TEST_DAY'))        -- helpers of the tests themselves
WHERE (SELECT COUNT(DISTINCT category) FROM test_result t
       WHERE t.subprogram = name AND t.category IN ('NORMAL','EDGE','INVALID')) < 3;
