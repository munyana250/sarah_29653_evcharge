/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 05_top_drivers.sql
   Purpose   : How much of all energy goes to the heaviest users? (RANK and cumulative share)
   ========================================================== */
WITH driver_totals AS (
  SELECT driver_id, COUNT(*) AS sessions, SUM(energy_kwh) AS energy_kwh
  FROM   charging_session WHERE status = 'CLOSED' GROUP BY driver_id
)
SELECT driver_id, sessions, energy_kwh, RANK() OVER (ORDER BY energy_kwh DESC) AS energy_rank,
       ROUND(100 * SUM(energy_kwh) OVER (ORDER BY energy_kwh DESC, driver_id ROWS UNBOUNDED PRECEDING) / SUM(energy_kwh) OVER (), 1) AS cumulative_pct
FROM   driver_totals ORDER BY energy_rank FETCH FIRST 15 ROWS ONLY;
