/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 03_running_energy.sql
   Purpose   : When did the busiest station pass each 500 kWh of energy? (running SUM OVER)
   ========================================================== */
-- Use: plan maintenance by energy delivered, not by calendar.
WITH busiest AS (
  SELECT station_id FROM charging_session GROUP BY station_id ORDER BY COUNT(*) DESC FETCH FIRST 1 ROW ONLY
), running AS (
  SELECT s.station_id, s.started_at, s.energy_kwh,
         SUM(s.energy_kwh) OVER (PARTITION BY s.station_id ORDER BY s.started_at, s.session_id
                                 ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS total_kwh
  FROM   charging_session s JOIN busiest b ON b.station_id = s.station_id
  WHERE  s.status = 'CLOSED'
)
SELECT station_id, FLOOR(total_kwh / 500) * 500 AS passed_kwh, MIN(started_at) AS first_passed_on,
       ROUND(MIN(started_at) - LAG(MIN(started_at)) OVER (ORDER BY FLOOR(total_kwh / 500))) AS days_since_last_step
FROM   running GROUP BY station_id, FLOOR(total_kwh / 500) ORDER BY passed_kwh;
