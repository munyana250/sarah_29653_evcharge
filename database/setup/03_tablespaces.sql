/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 03_tablespaces.sql
   Purpose   : Create the data, index and temporary tablespaces and set the admin defaults
   ========================================================== */
-- Run as SYSDBA.
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = wed_29653_sarah_evcharge_db;

-- Tables and indexes are kept apart so each can be sized, moved and backed up on its own.
CREATE TABLESPACE evcharge_data
  DATAFILE '/opt/oracle/oradata/FREE/wed_29653_sarah_evcharge_db/evcharge_data01.dbf'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE evcharge_idx
  DATAFILE '/opt/oracle/oradata/FREE/wed_29653_sarah_evcharge_db/evcharge_idx01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Temporary space is used for big sorts and joins. Nothing permanent is stored here.
CREATE TEMPORARY TABLESPACE evcharge_temp
  TEMPFILE '/opt/oracle/oradata/FREE/wed_29653_sarah_evcharge_db/evcharge_temp01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER sarah_admin DEFAULT TABLESPACE evcharge_data TEMPORARY TABLESPACE evcharge_temp;
ALTER USER sarah_admin QUOTA UNLIMITED ON evcharge_data QUOTA UNLIMITED ON evcharge_idx;
