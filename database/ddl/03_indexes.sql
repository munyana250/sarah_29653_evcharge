/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 03_indexes.sql
   Purpose   : Create foreign key, composite, unique and function-based indexes
   ========================================================== */
WHENEVER SQLERROR EXIT FAILURE
-- Oracle indexes primary and unique keys by itself, but NOT foreign keys.
-- ===== Foreign keys: faster joins, and no full-table lock when a parent row is deleted =====
CREATE INDEX idx_site_facility_type_id          ON site (facility_type_id)               TABLESPACE evcharge_idx;
CREATE INDEX idx_station_site_id                ON station (site_id)                     TABLESPACE evcharge_idx;
CREATE INDEX idx_driver_platform_id             ON driver (platform_id)                  TABLESPACE evcharge_idx;
CREATE INDEX idx_driver_site_site_id            ON driver_site (site_id)                 TABLESPACE evcharge_idx; -- driver_id is already first in the PK index
CREATE INDEX idx_invoice_tariff_id              ON invoice (tariff_id)                   TABLESPACE evcharge_idx;
CREATE INDEX idx_payment_invoice_id             ON payment (invoice_id)                  TABLESPACE evcharge_idx;
CREATE INDEX idx_maintenance_ticket_station_id  ON maintenance_ticket (station_id)       TABLESPACE evcharge_idx;
CREATE INDEX idx_maintenance_ticket_employee_id ON maintenance_ticket (employee_id)      TABLESPACE evcharge_idx;
-- invoice.session_id is covered by the index of uq_invoice_session_id.

-- ===== Composite: each starts with a foreign key column, so it also covers that key =====
CREATE INDEX idx_charging_session_driver_start  ON charging_session (driver_id, started_at)  TABLESPACE evcharge_idx; -- one driver's history, newest first
CREATE INDEX idx_charging_session_station_start ON charging_session (station_id, started_at) TABLESPACE evcharge_idx; -- one station's use over time
CREATE INDEX idx_invoice_status_due_date        ON invoice (status, due_date)                TABLESPACE evcharge_idx; -- find overdue invoices quickly

-- ===== Unique AND function-based: a business rule enforced by an index =====
-- The CASE is NULL for closed sessions, and NULLs are not indexed, so only OPEN sessions are compared.
-- A station can serve one car at a time, and a driver can charge one car at a time.
CREATE UNIQUE INDEX idx_session_open_station ON charging_session (CASE WHEN status = 'OPEN' THEN station_id END) TABLESPACE evcharge_idx;
CREATE UNIQUE INDEX idx_session_open_driver  ON charging_session (CASE WHEN status = 'OPEN' THEN driver_id  END) TABLESPACE evcharge_idx;

COLUMN index_name FORMAT A36
COLUMN table_name FORMAT A20
COLUMN tablespace_name FORMAT A14
COLUMN index_type FORMAT A22
SELECT index_name, table_name, uniqueness, index_type, tablespace_name
FROM   user_indexes WHERE index_type <> 'LOB' AND table_name NOT LIKE 'BIN$%' ORDER BY table_name, index_name;
