/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 01_rank_sites.sql
   Purpose   : Which sites earn the most, overall and inside their facility type? (RANK, DENSE_RANK)
   ========================================================== */
COLUMN facility_type FORMAT A26
WITH site_totals AS (
  SELECT st.site_id, ft.type_name AS facility_type, COUNT(*) AS sessions, NVL(SUM(i.amount_rwf), 0) AS revenue_rwf
  FROM   charging_session s
  JOIN   station st       ON st.station_id = s.station_id
  JOIN   site si          ON si.site_id = st.site_id
  JOIN   facility_type ft ON ft.facility_type_id = si.facility_type_id
  LEFT JOIN invoice i     ON i.session_id = s.session_id
  GROUP  BY st.site_id, ft.type_name
)
SELECT site_id, facility_type, sessions, revenue_rwf,
       RANK()       OVER (ORDER BY revenue_rwf DESC)                            AS overall_rank,
       DENSE_RANK() OVER (PARTITION BY facility_type ORDER BY revenue_rwf DESC) AS rank_in_type,
       ROUND(100 * RATIO_TO_REPORT(revenue_rwf) OVER (), 1)                     AS pct_of_revenue
FROM   site_totals ORDER BY overall_rank FETCH FIRST 12 ROWS ONLY;
