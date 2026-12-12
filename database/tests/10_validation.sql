/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 10_validation.sql
   Purpose   : Compare staging with the tables and look for orphans and broken rules
   ========================================================== */
PROMPT 1. Row counts: staging against the final tables (difference must be 0)
SELECT entity, in_staging, in_table, in_staging - in_table AS difference FROM (
  SELECT 'CHARGING_SESSION' AS entity, (SELECT COUNT(DISTINCT sessionid) FROM stg_charging_session) AS in_staging,
         (SELECT COUNT(*) FROM charging_session WHERE source_amount_usd IS NOT NULL) AS in_table UNION ALL
  SELECT 'DRIVER',  (SELECT COUNT(DISTINCT userid)     FROM stg_charging_session), (SELECT COUNT(*) FROM driver  WHERE driver_id  < 100000000) UNION ALL
  SELECT 'STATION', (SELECT COUNT(DISTINCT stationid)  FROM stg_charging_session), (SELECT COUNT(*) FROM station WHERE station_id < 1000000) UNION ALL
  SELECT 'SITE',    (SELECT COUNT(DISTINCT locationid) FROM stg_charging_session), (SELECT COUNT(*) FROM site    WHERE site_id    < 1000000) UNION ALL
  SELECT 'PLATFORM', (SELECT COUNT(DISTINCT platform)  FROM stg_charging_session), (SELECT COUNT(*) FROM platform) UNION ALL
  SELECT 'DRIVER_SITE', (SELECT COUNT(*) FROM (SELECT DISTINCT userid, locationid FROM stg_charging_session)), 
         -- only pairs from the dataset: a driver who visits a new site in the app adds a pair of their own
         (SELECT COUNT(*) FROM driver_site d WHERE EXISTS (SELECT 1 FROM stg_charging_session g
                                                           WHERE TO_NUMBER(g.userid) = d.driver_id AND TO_NUMBER(g.locationid) = d.site_id)));

PROMPT 2. Totals: no energy or money was lost (differences must be 0)
SELECT (SELECT SUM(TO_NUMBER(kwhtotal)) FROM stg_charging_session)
     - (SELECT SUM(energy_kwh) FROM charging_session WHERE source_amount_usd IS NOT NULL) AS kwh_difference,
       (SELECT SUM(TO_NUMBER(dollars)) FROM stg_charging_session)
     - (SELECT SUM(source_amount_usd) FROM charging_session) AS usd_difference
FROM dual;

PROMPT 3. Dropped columns really were derived: rows where the raw value disagrees (must be 0)
SELECT SUM(CASE WHEN TO_NUMBER(g.starttime) <> TO_NUMBER(TO_CHAR(s.started_at, 'HH24')) THEN 1 ELSE 0 END) AS wrong_hour,
       SUM(CASE WHEN ABS(TO_NUMBER(g.chargetimehrs) - (s.ended_at - s.started_at) * 24) > 0.001 THEN 1 ELSE 0 END) AS wrong_duration,
       SUM(CASE WHEN UPPER(g.weekday) <> TO_CHAR(s.started_at, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') THEN 1 ELSE 0 END) AS wrong_weekday
FROM   stg_charging_session g JOIN charging_session s ON s.session_id = TO_NUMBER(g.sessionid);

PROMPT 4. Children without a parent (must be 0)
SELECT (SELECT COUNT(*) FROM charging_session s WHERE NOT EXISTS (SELECT 1 FROM driver  d WHERE d.driver_id  = s.driver_id))  AS no_driver,
       (SELECT COUNT(*) FROM charging_session s WHERE NOT EXISTS (SELECT 1 FROM station t WHERE t.station_id = s.station_id)) AS no_station,
       (SELECT COUNT(*) FROM station t WHERE NOT EXISTS (SELECT 1 FROM site x WHERE x.site_id = t.site_id)) AS no_site,
       (SELECT COUNT(*) FROM invoice i WHERE NOT EXISTS (SELECT 1 FROM charging_session s WHERE s.session_id = i.session_id)) AS no_session,
       (SELECT COUNT(*) FROM payment p WHERE NOT EXISTS (SELECT 1 FROM invoice i WHERE i.invoice_id = p.invoice_id)) AS no_invoice
FROM dual;

PROMPT 5. Every session's (driver, site) pair exists in DRIVER_SITE (must be 0)
SELECT COUNT(*) AS missing_pairs
FROM   charging_session s JOIN station t ON t.station_id = s.station_id
WHERE  s.source_amount_usd IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM driver_site x WHERE x.driver_id = s.driver_id AND x.site_id = t.site_id);

PROMPT 6. Distances still unknown: 45 pairs, as counted in Phase II
SELECT COUNT(*) AS pairs, COUNT(distance_miles) AS known, COUNT(*) - COUNT(distance_miles) AS unknown FROM driver_site;

PROMPT 7. Invoice status agrees with the payments (must be 0)
SELECT COUNT(*) AS wrong_status FROM vw_invoice_balance
WHERE  (status = 'PAID' AND balance_rwf <> 0) OR (status <> 'PAID' AND balance_rwf <= 0);

PROMPT 8. Constraints that are not ENABLED and VALIDATED (must be no rows)
SELECT constraint_name, status, validated FROM user_constraints
WHERE  (status <> 'ENABLED' OR validated <> 'VALIDATED') AND table_name NOT LIKE 'BIN$%'
AND    constraint_type IN ('P','R','U','C')   -- view rules (types O and V) are never validated by Oracle;
