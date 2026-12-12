/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 03_explain_plan.sql
   Purpose   : Compare the execution plan of one query before and after its index
   ========================================================== */
-- Business query: the charging history of one driver in one month.
-- INVISIBLE hides an index from the optimizer without dropping it: a safe way to see "before".
PROMPT ===== BEFORE: index hidden =====
ALTER INDEX idx_charging_session_driver_start INVISIBLE;
EXPLAIN PLAN FOR
SELECT session_id, started_at, energy_kwh FROM charging_session
WHERE  driver_id = 30828105 AND started_at >= DATE '2015-06-01' AND started_at < DATE '2015-07-01';
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC +ROWS +COST +PREDICATE'));

PROMPT ===== AFTER: index visible =====
ALTER INDEX idx_charging_session_driver_start VISIBLE;
EXPLAIN PLAN FOR
SELECT session_id, started_at, energy_kwh FROM charging_session
WHERE  driver_id = 30828105 AND started_at >= DATE '2015-06-01' AND started_at < DATE '2015-07-01';
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC +ROWS +COST +PREDICATE'));
