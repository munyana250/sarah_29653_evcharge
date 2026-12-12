/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 05_staging_load.sql
   Purpose   : Load the raw CSV, unchanged, into a staging table of text columns
   ========================================================== */
/* Before running, copy the raw file to the database server (the container):
     docker exec oracle-free mkdir -p /opt/oracle/oradata/evcharge_raw
     docker cp data/raw/station_data_dataverse.csv oracle-free:/opt/oracle/oradata/evcharge_raw/
   An external table lets Oracle read the CSV as if it were a table. Nothing is stored twice. */
WHENEVER SQLERROR EXIT FAILURE
CREATE OR REPLACE DIRECTORY evcharge_raw_dir AS '/opt/oracle/oradata/evcharge_raw';

DROP TABLE IF EXISTS ext_charging_session PURGE;
DROP TABLE IF EXISTS stg_charging_session PURGE;
DROP TABLE IF EXISTS cleaning_log PURGE;

CREATE TABLE ext_charging_session (
  sessionid VARCHAR2(50), kwhtotal VARCHAR2(50), dollars VARCHAR2(50), created VARCHAR2(50), ended VARCHAR2(50),
  starttime VARCHAR2(50), endtime VARCHAR2(50), chargetimehrs VARCHAR2(50), weekday VARCHAR2(50), platform VARCHAR2(50),
  distance VARCHAR2(50), userid VARCHAR2(50), stationid VARCHAR2(50), locationid VARCHAR2(50), managervehicle VARCHAR2(50),
  facilitytype VARCHAR2(50), mon VARCHAR2(50), tues VARCHAR2(50), wed VARCHAR2(50), thurs VARCHAR2(50), fri VARCHAR2(50),
  sat VARCHAR2(50), sun VARCHAR2(50), reportedzip VARCHAR2(50)
)
ORGANIZATION EXTERNAL (
  TYPE ORACLE_LOADER DEFAULT DIRECTORY evcharge_raw_dir
  ACCESS PARAMETERS (
    RECORDS DELIMITED BY '\r\n' SKIP 1 NOBADFILE NODISCARDFILE NOLOGFILE
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' NOTRIM MISSING FIELD VALUES ARE NULL)
  LOCATION ('station_data_dataverse.csv')
) REJECT LIMIT 0;                                     -- stop if even one line cannot be read

-- Staging: every column is text, so no row can be refused because of a bad value.
CREATE TABLE stg_charging_session TABLESPACE evcharge_data AS SELECT * FROM ext_charging_session;

-- One row per cleaning step, filled by 06_clean.sql
CREATE TABLE cleaning_log (
  step_no      NUMBER(2)          CONSTRAINT pk_cleaning_log PRIMARY KEY USING INDEX TABLESPACE evcharge_idx,
  step_name    VARCHAR2(120 CHAR) CONSTRAINT nn_cleaning_log_name NOT NULL,
  rows_changed NUMBER(8)          CONSTRAINT nn_cleaning_log_rows NOT NULL
) TABLESPACE evcharge_data;

PROMPT Rows in staging (expected 3395)
SELECT COUNT(*) AS staging_rows FROM stg_charging_session;
COLUMN created FORMAT A20
COLUMN platform FORMAT A10
COLUMN distance FORMAT A12
COLUMN reportedzip FORMAT A12
SELECT sessionid, created, platform, distance, userid, reportedzip FROM stg_charging_session FETCH FIRST 3 ROWS ONLY;
