/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 08_constraint_tests.sql
   Purpose   : Prove each constraint type rejects bad data, showing the Oracle error
   ========================================================== */
-- Every statement below must FAIL. Nothing is saved: the script ends with ROLLBACK.
DECLARE
  v_wrong PLS_INTEGER := 0;

  PROCEDURE must_fail (p_type VARCHAR2, p_constraint VARCHAR2, p_sql VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    v_wrong := v_wrong + 1;
    DBMS_OUTPUT.PUT_LINE('FAIL  ' || p_type || ': the bad row was accepted');
  EXCEPTION
    WHEN OTHERS THEN
      IF INSTR(SQLERRM, UPPER(p_constraint)) > 0 THEN
        DBMS_OUTPUT.PUT_LINE('PASS  ' || RPAD(p_type, 22) || SUBSTR(REPLACE(SQLERRM, CHR(10), ' '), 1, 125));
      ELSE
        v_wrong := v_wrong + 1;
        DBMS_OUTPUT.PUT_LINE('FAIL  ' || p_type || ': unexpected error ' || SQLERRM);
      END IF;
  END must_fail;
BEGIN
  must_fail('PRIMARY KEY', 'pk_facility_type',
            q'[INSERT INTO facility_type VALUES (1, 'Duplicate id')]');
  must_fail('FOREIGN KEY', 'fk_station_site',
            q'[INSERT INTO station (site_id) VALUES (999)]');
  must_fail('NOT NULL', 'started_at',
            q'[INSERT INTO charging_session (driver_id, station_id) VALUES (30828105, 632920)]');
  must_fail('UNIQUE', 'uq_platform_platform_name',
            q'[INSERT INTO platform (platform_name) VALUES ('ios')]');
  must_fail('CHECK value list', 'ck_station_status',
            q'[UPDATE station SET status = 'BROKEN' WHERE station_id = 632920]');
  must_fail('CHECK number', 'ck_tariff_price',
            q'[UPDATE tariff SET price_per_kwh_rwf = -5]');
  must_fail('CHECK dates', 'ck_session_dates',
            q'[UPDATE charging_session SET ended_at = started_at - 1 WHERE session_id = 7093670]');
  must_fail('CHECK two columns', 'ck_session_status',
            q'[UPDATE charging_session SET status = 'OPEN' WHERE session_id = 7093670]');
  must_fail('UNIQUE (composite)', 'uq_tariff_band_from',
            q'[INSERT INTO tariff (band, price_per_kwh_rwf, effective_from) VALUES ('PEAK', 1, DATE '2025-10-01')]');

  -- Function-based unique index: first OPEN session on a station is fine, the second is refused
  INSERT INTO charging_session (driver_id, station_id, started_at) VALUES (30828105, 632920, SYSDATE);
  must_fail('UNIQUE INDEX (rule)', 'idx_session_open_station',
            q'[INSERT INTO charging_session (driver_id, station_id, started_at) VALUES (35897499, 632920, SYSDATE)]');
  ROLLBACK;

  -- DEFAULT: a driver inserted without a status becomes ACTIVE
  DECLARE
    v_status driver.status%TYPE;
  BEGIN
    INSERT INTO driver (platform_id) SELECT MIN(platform_id) FROM platform;
    SELECT status INTO v_status FROM driver WHERE driver_id = (SELECT MAX(driver_id) FROM driver);
    DBMS_OUTPUT.PUT_LINE(CASE WHEN v_status = 'ACTIVE' THEN 'PASS  ' ELSE 'FAIL  ' END || 'DEFAULT               status = ' || v_status);
    ROLLBACK;
  END;
  DBMS_OUTPUT.PUT_LINE('Wrong results: ' || v_wrong || ' (expected 0)');
END;
/
PROMPT Status of every constraint
COLUMN constraint_name FORMAT A34
COLUMN table_name FORMAT A20
SELECT constraint_name,
       DECODE(constraint_type, 'P','PRIMARY KEY', 'R','FOREIGN KEY', 'U','UNIQUE', 'C','CHECK / NOT NULL') AS type,
       table_name, status, validated, generated
FROM   user_constraints
WHERE  constraint_type IN ('P','R','U','C') AND table_name NOT LIKE 'BIN$%'
ORDER  BY table_name, constraint_type, constraint_name;

PROMPT Constraints with a system-generated name (expected: no rows)
SELECT constraint_name, table_name FROM user_constraints
WHERE  generated = 'GENERATED NAME' AND table_name NOT LIKE 'BIN$%';
