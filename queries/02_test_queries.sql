/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_test_queries.sql
   Purpose   : Joins, GROUP BY, HAVING, subqueries and views
   ========================================================== */
COLUMN facility_type FORMAT A26
COLUMN platform_name FORMAT A14
COLUMN site_label FORMAT A14
PROMPT 1. JOIN + GROUP BY: which type of facility uses the most energy?
SELECT ft.type_name AS facility_type, COUNT(*) AS sessions, ROUND(SUM(s.energy_kwh)) AS total_kwh, ROUND(AVG(s.energy_kwh),2) AS avg_kwh
FROM   charging_session s JOIN station st ON st.station_id = s.station_id
JOIN   site si ON si.site_id = st.site_id JOIN facility_type ft ON ft.facility_type_id = si.facility_type_id
GROUP  BY ft.type_name ORDER BY total_kwh DESC;
PROMPT 2. GROUP BY + HAVING: stations with more than 100 sessions
SELECT station_id, COUNT(*) AS sessions FROM charging_session GROUP BY station_id HAVING COUNT(*) > 100 ORDER BY sessions DESC;
PROMPT 3. Subquery: the 5 longest sessions that used more energy than the average session
SELECT session_id, driver_id, energy_kwh, ROUND((ended_at - started_at)*24,1) AS hours
FROM   charging_session WHERE energy_kwh > (SELECT AVG(energy_kwh) FROM charging_session)
ORDER  BY hours DESC FETCH FIRST 5 ROWS ONLY;
PROMPT 4. Correlated subquery: how many drivers have never paid?
SELECT COUNT(*) AS drivers_never_paid FROM driver d
WHERE NOT EXISTS (SELECT 1 FROM charging_session s WHERE s.driver_id = d.driver_id AND s.source_amount_usd > 0);
PROMPT 5. View vw_session_details
SELECT session_id, platform_name, site_label, facility_type, duration_hours, energy_kwh, home_distance_km
FROM   vw_session_details ORDER BY started_at FETCH FIRST 5 ROWS ONLY;
PROMPT 6. View vw_monthly_site_summary
SELECT site_id, TO_CHAR(month_start,'YYYY-MM') AS month, sessions, drivers, energy_kwh, billed_rwf
FROM   vw_monthly_site_summary ORDER BY sessions DESC FETCH FIRST 5 ROWS ONLY;
PROMPT 7. View vw_invoice_balance is READ ONLY: this update must fail (ORA-42399)
SELECT COUNT(*) AS invoices FROM vw_invoice_balance;
UPDATE vw_invoice_balance SET amount_rwf = 0;
PROMPT 8. View vw_active_driver has CHECK OPTION: this update must fail (ORA-01402)
SELECT COUNT(*) AS active_drivers FROM vw_active_driver;
UPDATE vw_active_driver SET status = 'SUSPENDED' WHERE driver_id = 30828105;
PROMPT 9. View vw_station_status
SELECT status, COUNT(*) AS stations, SUM(open_tickets) AS open_tickets FROM vw_station_status GROUP BY status;
ROLLBACK;
