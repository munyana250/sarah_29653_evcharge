/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 01_create_pdb.sql
   Purpose   : Create the project pluggable database, open it and save its state
   ========================================================== */
-- Run as SYSDBA in the CDB root:  @01_create_pdb.sql <admin_password>
-- The password comes in as a parameter, so it is never written in this file.
SET VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE
DEFINE admin_pwd = '&1'

-- PDB$SEED is Oracle's empty template. FILE_NAME_CONVERT copies its files into our own folder.
CREATE PLUGGABLE DATABASE wed_29653_sarah_evcharge_db
  ADMIN USER sarah_admin IDENTIFIED BY "&admin_pwd"
  FILE_NAME_CONVERT = ('/opt/oracle/oradata/FREE/pdbseed/',
                       '/opt/oracle/oradata/FREE/wed_29653_sarah_evcharge_db/');

-- A new PDB starts MOUNTED. Open it for use.
ALTER PLUGGABLE DATABASE wed_29653_sarah_evcharge_db OPEN;

-- Without SAVE STATE the PDB would stay closed after a database restart.
ALTER PLUGGABLE DATABASE wed_29653_sarah_evcharge_db SAVE STATE;

COLUMN name FORMAT A32
SELECT name, open_mode FROM v$pdbs;

/* To start again (this deletes the PDB and ALL its data):
   ALTER PLUGGABLE DATABASE wed_29653_sarah_evcharge_db CLOSE IMMEDIATE;
   DROP PLUGGABLE DATABASE wed_29653_sarah_evcharge_db INCLUDING DATAFILES; */
