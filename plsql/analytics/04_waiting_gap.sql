/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 04_waiting_gap.sql
   Purpose   : At which stations does the next driver plug in soon after the last one leaves? (LEAD)
   ========================================================== */
-- A short gap on the same day suggests drivers are waiting for that station.
WITH gaps AS (
  SELECT station_id, started_at, ended_at,
         LEAD(started_at) OVER (PARTITION BY station_id ORDER BY started_at) AS next_start
  FROM   charging_session WHERE status = 'CLOSED'
)
SELECT station_id, COUNT(*) AS same_day_handovers,
       SUM(CASE WHEN (next_start - ended_at) * 24 * 60 <= 30 THEN 1 ELSE 0 END) AS within_30_min,
       ROUND(100 * SUM(CASE WHEN (next_start - ended_at) * 24 * 60 <= 30 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_within_30_min,
       ROUND(MEDIAN((next_start - ended_at) * 24 * 60)) AS median_gap_min
FROM   gaps WHERE TRUNC(next_start) = TRUNC(ended_at) AND next_start >= ended_at
GROUP  BY station_id HAVING COUNT(*) >= 20
ORDER  BY pct_within_30_min DESC FETCH FIRST 8 ROWS ONLY;
