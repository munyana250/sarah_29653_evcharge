/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 01_trace_one_record.sql
   Purpose   : In-class demo: rebuild one raw record from the 3NF tables
   ========================================================== */
PROMPT The raw row in staging
COLUMN created FORMAT A20
COLUMN platform FORMAT A8
COLUMN distance FORMAT A10
SELECT SUBSTR(sessionid,1,10) AS sessionid, kwhtotal, created, platform, distance, SUBSTR(userid,1,10) AS userid,
       SUBSTR(stationid,1,8) AS stationid, SUBSTR(locationid,1,8) AS locationid
FROM   stg_charging_session WHERE sessionid = '7093670';
PROMPT The same record, rebuilt from seven tables
COLUMN facility_type FORMAT A25
COLUMN platform_name FORMAT A14
SELECT s.session_id, s.energy_kwh, TO_CHAR(s.started_at,'YYYY-MM-DD HH24:MI:SS') AS started_at, p.platform_name,
       ds.distance_miles, s.driver_id, s.station_id, st.site_id, ft.type_name AS facility_type
FROM   charging_session s
JOIN   driver d         ON d.driver_id = s.driver_id
JOIN   platform p       ON p.platform_id = d.platform_id
JOIN   station st       ON st.station_id = s.station_id
JOIN   site si          ON si.site_id = st.site_id
JOIN   facility_type ft ON ft.facility_type_id = si.facility_type_id
JOIN   driver_site ds   ON ds.driver_id = s.driver_id AND ds.site_id = st.site_id
WHERE  s.session_id = 7093670;
PROMPT Why DRIVER_SITE is needed: the same driver has a different distance at each site
SELECT driver_id, site_id, distance_miles FROM driver_site WHERE driver_id = 30828105;
