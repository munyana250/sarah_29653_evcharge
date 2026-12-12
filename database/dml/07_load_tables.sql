/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 07_load_tables.sql
   Purpose   : Move clean data from staging to the final tables, parents first
   ========================================================== */
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
-- Re-runnable: empty the tables first, children before parents.
DELETE FROM payment;
DELETE FROM invoice;
DELETE FROM maintenance_ticket;
DELETE FROM charging_session;
DELETE FROM driver_site;
DELETE FROM driver;
DELETE FROM station;
DELETE FROM site;
DELETE FROM facility_type;
DELETE FROM platform;
DELETE FROM tariff;
DELETE FROM employee;
DELETE FROM app_config;

-- ===== From the dataset =====
-- Labels come from the authors' data dictionary (see data/dataset_card.md)
INSERT INTO facility_type (facility_type_id, type_name)
VALUES (1, 'Manufacturing'), (2, 'Office'), (3, 'Research and Development'), (4, 'Other');

INSERT INTO platform (platform_name)
SELECT DISTINCT platform FROM stg_charging_session ORDER BY platform;

INSERT INTO site (site_id, facility_type_id)
SELECT DISTINCT TO_NUMBER(locationid), TO_NUMBER(facilitytype) FROM stg_charging_session;

INSERT INTO station (station_id, site_id)
SELECT DISTINCT TO_NUMBER(stationid), TO_NUMBER(locationid) FROM stg_charging_session;

INSERT INTO driver (driver_id, platform_id, is_manager_vehicle, has_reported_zip)
SELECT DISTINCT TO_NUMBER(s.userid), p.platform_id,
       DECODE(s.managervehicle, '1', 'Y', 'N'), DECODE(s.reportedzip, '1', 'Y', 'N')
FROM   stg_charging_session s JOIN platform p ON p.platform_name = s.platform;

-- MAX ignores NULLs, so a distance known in any session of the pair is kept.
INSERT INTO driver_site (driver_id, site_id, distance_miles)
SELECT TO_NUMBER(userid), TO_NUMBER(locationid), MAX(TO_NUMBER(distance))
FROM   stg_charging_session GROUP BY userid, locationid;

INSERT INTO charging_session (session_id, driver_id, station_id, started_at, ended_at, energy_kwh, status, source_amount_usd)
SELECT TO_NUMBER(sessionid), TO_NUMBER(userid), TO_NUMBER(stationid),
       TO_DATE(created, 'YYYY-MM-DD HH24:MI:SS'), TO_DATE(ended, 'YYYY-MM-DD HH24:MI:SS'),
       TO_NUMBER(kwhtotal), 'CLOSED', TO_NUMBER(dollars)
FROM   stg_charging_session;

-- ===== Reference data for our system (not from the dataset) =====
-- PROJECT ASSUMPTION: these selling prices are ours. Context: a Rwandan charging operator pays
-- 110 RWF per kWh for electricity since 2025-10-01 (see docs/research/research_log.md).
INSERT INTO tariff (band, price_per_kwh_rwf, effective_from)
VALUES ('OFF_PEAK', 250, DATE '2025-10-01'), ('PEAK', 300, DATE '2025-10-01');

-- DEMO STAFF: role names only, not real people.
INSERT INTO employee (full_name, db_username, job_role)
VALUES ('System Administrator', 'SARAH_ADMIN', 'ADMIN'),
       ('Demo Finance Clerk',   'EVC_CLERK',   'FINANCE'),
       ('Demo Analyst',         'EVC_ANALYST', 'OPERATIONS'),
       ('Demo Technician',      NULL,          'TECHNICIAN');

INSERT INTO app_config (config_key, config_value, description) VALUES
  ('USD_TO_RWF',       '1476.1896',     'RWF for 1 USD. Source: mataf.net, rate of 2026-12-10. Check against bnr.rw'),
  ('PEAK_START_HOUR',  '17',            'First hour of the PEAK band. Project assumption'),
  ('PEAK_END_HOUR',    '23',            'PEAK ends when this hour starts. Project assumption'),
  ('INVOICE_DUE_DAYS', '14',            'Days a driver has to pay. Project assumption'),
  ('MAX_SESSION_KWH',  '150',           'Largest energy accepted for one session. Larger values are meter errors'),
  ('BUSINESS_TZ',      'Africa/Kigali', 'Time zone of the business. The server clock runs in UTC');
COMMIT;

PROMPT Rows loaded
SELECT 'FACILITY_TYPE' AS table_name, COUNT(*) AS row_count FROM facility_type UNION ALL
SELECT 'PLATFORM', COUNT(*) FROM platform UNION ALL
SELECT 'SITE', COUNT(*) FROM site UNION ALL
SELECT 'STATION', COUNT(*) FROM station UNION ALL
SELECT 'DRIVER', COUNT(*) FROM driver UNION ALL
SELECT 'DRIVER_SITE', COUNT(*) FROM driver_site UNION ALL
SELECT 'CHARGING_SESSION', COUNT(*) FROM charging_session UNION ALL
SELECT 'TARIFF', COUNT(*) FROM tariff UNION ALL
SELECT 'EMPLOYEE', COUNT(*) FROM employee UNION ALL
SELECT 'APP_CONFIG', COUNT(*) FROM app_config;

-- Fresh statistics help the optimizer choose good execution plans.
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);
