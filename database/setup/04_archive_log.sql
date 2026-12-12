/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 04_archive_log.sql
   Purpose   : Show the archive log mode and document how to enable it
   ========================================================== */
-- Run as SYSDBA in the CDB root.

/* Why ARCHIVELOG cannot be enabled for one PDB:
   All PDBs share one set of online redo log files and one control file, which belong to the CDB.
   Archiving copies those shared redo files, and they mix the changes of every PDB.
   Oracle therefore cannot archive "only our part": the mode is a setting of the whole CDB.
   Changing it needs SYSDBA and a restart of the instance, which stops every PDB. */

SELECT name, log_mode, cdb FROM v$database;
ARCHIVE LOG LIST

/* Steps to enable it (LOCAL INSTALLATION ONLY, never on the shared lab server).
   They are in a comment because this local CDB was already in ARCHIVELOG mode when this script
   first ran on 2026-12-12, so a restart was not needed.

   SHUTDOWN IMMEDIATE
   STARTUP MOUNT
   ALTER DATABASE ARCHIVELOG;
   ALTER DATABASE OPEN;
   ALTER PLUGGABLE DATABASE ALL OPEN;      -- our PDB also reopens by itself (SAVE STATE)
   SELECT log_mode FROM v$database;        */

/* Task 5, Enterprise Manager Express (port 55 + last two digits of 29653 = 5553).
   EM Express was removed in Oracle Database 23ai, so this PDB cannot use it. On 19c or 21c:
   EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5553);
   then open https://localhost:5553/em
   We use SQL Developer instead, as the brief allows: see queries/07_tablespaces_page.sql. */
