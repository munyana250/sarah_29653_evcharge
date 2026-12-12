/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_create_user.sql
   Purpose   : Give the PDB admin user the DBA role inside the PDB
   ========================================================== */
-- Run as SYSDBA. The user was created with the PDB (ADMIN USER clause in script 01).
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = wed_29653_sarah_evcharge_db;

-- The grant is made inside the PDB, so sarah_admin has no power over the CDB or other PDBs.
GRANT DBA TO sarah_admin;

COLUMN username FORMAT A15
COLUMN granted_role FORMAT A15
SELECT u.username, u.account_status, r.granted_role
FROM   dba_users u JOIN dba_role_privs r ON r.grantee = u.username
WHERE  u.username = 'SARAH_ADMIN';
