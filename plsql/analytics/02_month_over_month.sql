/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_month_over_month.sql
   Purpose   : Is the business growing from one month to the next? (LAG)
   ========================================================== */
WITH monthly AS (
  SELECT TRUNC(s.started_at, 'MM') AS month_start, COUNT(*) AS sessions, NVL(SUM(i.amount_rwf), 0) AS revenue_rwf
  FROM   charging_session s LEFT JOIN invoice i ON i.session_id = s.session_id
  WHERE  s.source_amount_usd IS NOT NULL GROUP BY TRUNC(s.started_at, 'MM')
)
SELECT TO_CHAR(month_start, 'YYYY-MM') AS month, sessions,
       sessions - LAG(sessions) OVER (ORDER BY month_start) AS change_in_sessions,
       ROUND(100 * (sessions / LAG(sessions) OVER (ORDER BY month_start) - 1), 1) AS growth_pct,
       revenue_rwf,
       revenue_rwf - LAG(revenue_rwf) OVER (ORDER BY month_start) AS change_in_revenue
FROM   monthly ORDER BY month_start;
