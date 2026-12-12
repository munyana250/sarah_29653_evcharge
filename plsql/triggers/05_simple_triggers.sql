/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 05_simple_triggers.sql
   Purpose   : Simple statement-level triggers that enforce the day rule on 12 tables
   ========================================================== */
-- BEFORE ... : the check happens before any row is touched.
-- Statement level (no FOR EACH ROW): the rule depends on the day, not on the row, so once per statement is enough.
-- INSERTING / UPDATING / DELETING tell the trigger which operation fired it.
CREATE OR REPLACE TRIGGER trg_facility_type_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON facility_type
BEGIN
  prc_enforce_day_rule('FACILITY_TYPE', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_platform_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON platform
BEGIN
  prc_enforce_day_rule('PLATFORM', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_site_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON site
BEGIN
  prc_enforce_day_rule('SITE', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_station_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON station
BEGIN
  prc_enforce_day_rule('STATION', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_driver_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON driver
BEGIN
  prc_enforce_day_rule('DRIVER', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_driver_site_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON driver_site
BEGIN
  prc_enforce_day_rule('DRIVER_SITE', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_charging_session_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON charging_session
BEGIN
  prc_enforce_day_rule('CHARGING_SESSION', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_invoice_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON invoice
BEGIN
  prc_enforce_day_rule('INVOICE', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_tariff_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON tariff
BEGIN
  prc_enforce_day_rule('TARIFF', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_employee_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON employee
BEGIN
  prc_enforce_day_rule('EMPLOYEE', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_maintenance_ticket_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON maintenance_ticket
BEGIN
  prc_enforce_day_rule('MAINTENANCE_TICKET', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_holidays_day_rule
BEFORE INSERT OR UPDATE OR DELETE ON holidays
BEGIN
  prc_enforce_day_rule('HOLIDAYS', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
