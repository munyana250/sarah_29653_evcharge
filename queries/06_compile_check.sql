/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 06_compile_check.sql
   Purpose   : Prove that every PL/SQL object compiled, and show the code of one procedure from the database
   ========================================================== */
PROMPT 1. Compilation errors (expected: no rows)
SELECT name, type, line, text FROM user_errors;
PROMPT 2. Invalid objects (expected: no rows)
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
PROMPT 3. Our PL/SQL objects
COLUMN object_name FORMAT A32
COLUMN object_type FORMAT A14
COLUMN status FORMAT A8
SELECT object_type, object_name, status FROM user_objects
WHERE  object_type IN ('PROCEDURE','FUNCTION','PACKAGE','PACKAGE BODY','TRIGGER') ORDER BY object_type, object_name;
PROMPT 4. The code of prc_end_session, as stored in the database
SET HEADING OFF FEEDBACK OFF
COLUMN code FORMAT A150
SELECT RTRIM(REPLACE(text, CHR(10))) AS code FROM user_source WHERE name = 'PRC_END_SESSION' ORDER BY line;
SET HEADING ON FEEDBACK ON
