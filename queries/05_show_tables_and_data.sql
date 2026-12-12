/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 05_show_tables_and_data.sql
   Purpose   : List the tables with their row counts, and show sample rows
   ========================================================== */
SET FEEDBACK OFF
PROMPT 1. Tables and number of rows
COLUMN table_name FORMAT A24
COLUMN tablespace_name FORMAT A16
SELECT t.table_name, t.tablespace_name,
       TO_NUMBER(EXTRACTVALUE(XMLTYPE(DBMS_XMLGEN.GETXML('SELECT COUNT(*) c FROM ' || t.table_name)), '/ROWSET/ROW/C')) AS row_count
FROM   user_tables t
WHERE  t.external = 'NO'
ORDER  BY t.table_name;
PROMPT
PROMPT 2. Sample rows of CHARGING_SESSION
COLUMN started FORMAT A16
COLUMN ended FORMAT A16
COLUMN status FORMAT A10
SELECT session_id, driver_id, station_id, TO_CHAR(started_at,'YYYY-MM-DD HH24:MI') AS started,
       TO_CHAR(ended_at,'YYYY-MM-DD HH24:MI') AS ended, energy_kwh, status, source_amount_usd
FROM   charging_session ORDER BY started_at FETCH FIRST 8 ROWS ONLY;
PROMPT
PROMPT 3. Sample rows of INVOICE with the payments
COLUMN method FORMAT A8
COLUMN payment_status FORMAT A14
SELECT i.invoice_id, i.session_id, i.amount_rwf, i.status, p.payment_id, p.amount_rwf AS paid_rwf, p.method, p.status AS payment_status
FROM   invoice i JOIN payment p ON p.invoice_id = i.invoice_id ORDER BY i.invoice_id FETCH FIRST 8 ROWS ONLY;
SET FEEDBACK ON
