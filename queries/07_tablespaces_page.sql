/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 07_tablespaces_page.sql
   Purpose   : PDB, user, date and tablespaces in one grid (Phase III, Task 5)
   ========================================================== */
-- EM Express does not exist in Oracle Free 23ai and later, and the DBA panel of SQL Developer for VS Code has no tablespaces page.
-- This query shows the same information. In VS Code: click inside it and press Run Statement.
SELECT CAST(SYS_CONTEXT('USERENV','CON_NAME') AS VARCHAR2(30)) AS pdb_name,
       USER                                   AS db_user,
       TO_CHAR(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali','YYYY-MM-DD HH24:MI') AS kigali_time,
       t.tablespace_name,
       t.contents,
       t.status,
       ROUND(f.bytes / 1024 / 1024)           AS size_mb,
       f.autoextensible                       AS autoextend,
       ROUND(f.maxbytes / 1024 / 1024)        AS max_mb
FROM   dba_tablespaces t
JOIN   (SELECT tablespace_name, bytes, autoextensible, maxbytes FROM dba_data_files
        UNION ALL
        SELECT tablespace_name, bytes, autoextensible, maxbytes FROM dba_temp_files) f
  ON   f.tablespace_name = t.tablespace_name
WHERE  t.tablespace_name LIKE 'EVCHARGE%'
ORDER  BY t.tablespace_name;
