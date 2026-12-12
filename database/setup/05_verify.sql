/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 05_verify.sql
   Purpose   : Prove that the PDB, user, tablespaces and log mode are correct
   ========================================================== */
-- Run as sarah_admin, connected to the project PDB. The DBA role is enough here.
SET LINESIZE 150 PAGESIZE 50
COLUMN pdb_name FORMAT A30
COLUMN connected_user FORMAT A15
COLUMN name FORMAT A30
COLUMN username FORMAT A14
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
COLUMN tablespace_name FORMAT A16

PROMPT 1. Who and where am I?
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS connected_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM   dual;

PROMPT 2. The PDB exists and is open
SELECT name, open_mode FROM v$pdbs;

PROMPT 3. Default and temporary tablespaces of the admin user
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users WHERE username = 'SARAH_ADMIN';

PROMPT 4. Size, autoextend and maximum size of each tablespace
SELECT tablespace_name, bytes/1048576 AS size_mb, autoextensible,
       increment_by * 8192/1048576 AS next_mb, maxbytes/1048576 AS max_mb
FROM   dba_data_files WHERE tablespace_name LIKE 'EVCHARGE%'
UNION ALL
SELECT tablespace_name, bytes/1048576, autoextensible,
       increment_by * 8192/1048576, maxbytes/1048576
FROM   dba_temp_files WHERE tablespace_name LIKE 'EVCHARGE%';

PROMPT 5. Quotas (-1 means unlimited)
SELECT tablespace_name, username, max_bytes FROM dba_ts_quotas WHERE username = 'SARAH_ADMIN';

PROMPT 6. Archive log mode
SELECT log_mode FROM v$database;
