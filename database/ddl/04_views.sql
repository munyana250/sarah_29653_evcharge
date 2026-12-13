/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 04_views.sql
   Purpose   : Create reporting, summary and protected views
   ========================================================== */
WHENEVER SQLERROR EXIT FAILURE
-- 1. Reporting view: joins eight tables so that a reader sees names instead of ids.
CREATE OR REPLACE VIEW vw_session_details AS
SELECT s.session_id, s.driver_id, p.platform_name,
       s.station_id, st.site_id, NVL(si.site_name, 'Site ' || si.site_id) AS site_label, ft.type_name AS facility_type,
       s.started_at, s.ended_at,
       ROUND((s.ended_at - s.started_at) * 24, 2) AS duration_hours,      -- date - date = days
       ROUND(ds.distance_miles * 1.609344, 1)     AS home_distance_km,    -- exact miles-to-km factor
       s.energy_kwh, s.status AS session_status,
       i.invoice_id, i.amount_rwf, i.status AS invoice_status
FROM   charging_session s
JOIN   driver        d  ON d.driver_id   = s.driver_id
JOIN   platform      p  ON p.platform_id = d.platform_id
JOIN   station       st ON st.station_id = s.station_id
JOIN   site          si ON si.site_id    = st.site_id
JOIN   facility_type ft ON ft.facility_type_id = si.facility_type_id
LEFT JOIN driver_site ds ON ds.driver_id = s.driver_id AND ds.site_id = st.site_id
LEFT JOIN invoice     i  ON i.session_id = s.session_id;                  -- free sessions have no invoice

-- 2. Summary view: one row per site and month.
CREATE OR REPLACE VIEW vw_monthly_site_summary AS
SELECT st.site_id, TRUNC(s.started_at, 'MM') AS month_start,
       COUNT(*)                          AS sessions,
       COUNT(DISTINCT s.driver_id)       AS drivers,
       ROUND(SUM(s.energy_kwh), 1)       AS energy_kwh,
       NVL(SUM(i.amount_rwf), 0)         AS billed_rwf
FROM   charging_session s
JOIN   station st     ON st.station_id = s.station_id
LEFT JOIN invoice i   ON i.session_id  = s.session_id
GROUP  BY st.site_id, TRUNC(s.started_at, 'MM');

-- 3. Protected view, WITH READ ONLY: money figures may be read but never changed through it.
--    Failed payments are not money received, so they do not reduce the balance.
CREATE OR REPLACE VIEW vw_invoice_balance AS
SELECT i.invoice_id, i.session_id, s.driver_id, i.amount_rwf,
       NVL(p.paid_rwf, 0)                AS paid_rwf,
       i.amount_rwf - NVL(p.paid_rwf, 0) AS balance_rwf,
       i.issued_at, i.due_date, i.status
FROM   invoice i
JOIN   charging_session s ON s.session_id = i.session_id
LEFT JOIN (SELECT invoice_id, SUM(amount_rwf) AS paid_rwf
           FROM   payment WHERE status IN ('APPROVED','RECONCILED')
           GROUP  BY invoice_id) p ON p.invoice_id = i.invoice_id
WITH READ ONLY CONSTRAINT ro_vw_invoice_balance;

-- 4. Protected view, WITH CHECK OPTION: staff may edit ACTIVE drivers through it,
--    but cannot suspend one here, because the row would then leave the view.
CREATE OR REPLACE VIEW vw_active_driver AS
SELECT driver_id, platform_id, is_manager_vehicle, has_reported_zip, status
FROM   driver
WHERE  status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_driver;

-- 5. Station board, used by the app.
CREATE OR REPLACE VIEW vw_station_status AS
SELECT st.station_id, st.site_id, ft.type_name AS facility_type, st.status,
       (SELECT COUNT(*) FROM maintenance_ticket t
        WHERE  t.station_id = st.station_id AND t.closed_at IS NULL) AS open_tickets
FROM   station st
JOIN   site si          ON si.site_id = st.site_id
JOIN   facility_type ft ON ft.facility_type_id = si.facility_type_id
WITH READ ONLY CONSTRAINT ro_vw_station_status;

-- 6. Faults that are not repaired yet, for the maintenance page of the app.
CREATE OR REPLACE VIEW vw_open_ticket AS
SELECT ticket_id, station_id, fault_description, opened_at
FROM   maintenance_ticket
WHERE  closed_at IS NULL
WITH READ ONLY CONSTRAINT ro_vw_open_ticket;

COLUMN view_name FORMAT A28
SELECT view_name, read_only FROM user_views ORDER BY view_name;
