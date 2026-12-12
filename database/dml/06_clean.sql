/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 06_clean.sql
   Purpose   : Clean the staging data and record how many rows each step changed
   ========================================================== */
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
-- The values stay as text here. The conversion to NUMBER and DATE happens in 07_load_tables.sql.
DECLARE
  -- SQL%ROWCOUNT = rows changed by the last statement. It is PL/SQL, so it cannot be written
  -- inside an INSERT. We pass it to this small local procedure instead.
  PROCEDURE log_step (p_no cleaning_log.step_no%TYPE, p_name cleaning_log.step_name%TYPE, p_rows PLS_INTEGER) IS
  BEGIN
    INSERT INTO cleaning_log (step_no, step_name, rows_changed) VALUES (p_no, p_name, p_rows);
  END log_step;
BEGIN
  DELETE FROM cleaning_log;

  -- 1. Trim spaces. The WHERE means we count only rows that really change.
  UPDATE stg_charging_session
  SET    sessionid = TRIM(sessionid), userid = TRIM(userid), stationid = TRIM(stationid), locationid = TRIM(locationid),
         platform = TRIM(platform), distance = TRIM(distance), created = TRIM(created), ended = TRIM(ended)
  WHERE  sessionid <> TRIM(sessionid) OR userid <> TRIM(userid) OR stationid <> TRIM(stationid)
     OR  locationid <> TRIM(locationid) OR platform <> TRIM(platform) OR distance <> TRIM(distance)
     OR  created <> TRIM(created) OR ended <> TRIM(ended);
  log_step(1, 'Trim spaces', SQL%ROWCOUNT);

  -- 2. One spelling per platform
  UPDATE stg_charging_session SET platform = LOWER(platform) WHERE platform <> LOWER(platform);
  log_step(2, 'Merge spelling variants of platform (lower case)', SQL%ROWCOUNT);

  -- 3. 'NA' is a word, not a distance. NULL is how a database says "unknown".
  UPDATE stg_charging_session SET distance = NULL WHERE UPPER(distance) = 'NA';
  log_step(3, 'Distance NA changed to NULL', SQL%ROWCOUNT);

  -- 4 and 5. The century is wrong: 0014 means 2014.
  -- We change the text, because adding 2000 years to a date in the year 14 crosses a calendar reform.
  UPDATE stg_charging_session SET created = '20' || SUBSTR(created, 3) WHERE created LIKE '00%';
  log_step(4, 'Fix century in created (0014 to 2014)', SQL%ROWCOUNT);
  UPDATE stg_charging_session SET ended = '20' || SUBSTR(ended, 3) WHERE ended LIKE '00%';
  log_step(5, 'Fix century in ended (0014 to 2014)', SQL%ROWCOUNT);

  -- 6. Remove repeated sessions, keeping the first copy
  DELETE FROM stg_charging_session
  WHERE  ROWID NOT IN (SELECT MIN(ROWID) FROM stg_charging_session GROUP BY sessionid);
  log_step(6, 'Remove duplicate sessions', SQL%ROWCOUNT);

  COMMIT;
END;
/
COLUMN step_name FORMAT A52
SELECT * FROM cleaning_log ORDER BY step_no;

PROMPT Values that still cannot be converted (expected: 0 in every column)
SELECT SUM(CASE WHEN VALIDATE_CONVERSION(created AS DATE, 'YYYY-MM-DD HH24:MI:SS') = 0 THEN 1 ELSE 0 END) AS bad_created,
       SUM(CASE WHEN VALIDATE_CONVERSION(ended   AS DATE, 'YYYY-MM-DD HH24:MI:SS') = 0 THEN 1 ELSE 0 END) AS bad_ended,
       SUM(CASE WHEN VALIDATE_CONVERSION(kwhtotal AS NUMBER) = 0 THEN 1 ELSE 0 END) AS bad_kwh,
       SUM(CASE WHEN VALIDATE_CONVERSION(dollars  AS NUMBER) = 0 THEN 1 ELSE 0 END) AS bad_dollars,
       SUM(CASE WHEN VALIDATE_CONVERSION(distance AS NUMBER) = 0 THEN 1 ELSE 0 END) AS bad_distance
FROM   stg_charging_session;
