/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 09_cascade_tests.sql
   Purpose   : Show ON DELETE CASCADE, ON DELETE SET NULL, NO ACTION and a safe key change
   ========================================================== */
-- Test rows are created, used and rolled back. Real data does not change.
PROMPT ===== 1. ON DELETE CASCADE: DRIVER to DRIVER_SITE =====
INSERT INTO driver (driver_id, platform_id) SELECT 999999001, MIN(platform_id) FROM platform;
INSERT INTO driver_site (driver_id, site_id, distance_miles) VALUES (999999001, 461655, 3), (999999001, 202527, 8);
SELECT COUNT(*) AS child_rows_before FROM driver_site WHERE driver_id = 999999001;
DELETE FROM driver WHERE driver_id = 999999001;
PROMPT The two child rows were deleted with the parent (expected 0):
SELECT COUNT(*) AS child_rows_after FROM driver_site WHERE driver_id = 999999001;

PROMPT ===== 2. ON DELETE SET NULL: EMPLOYEE to MAINTENANCE_TICKET =====
INSERT INTO employee (employee_id, full_name, job_role) VALUES (999901, 'Test Technician', 'TECHNICIAN');
INSERT INTO maintenance_ticket (ticket_id, station_id, employee_id, fault_description, opened_at)
VALUES (999999001, 632920, 999901, 'Test fault', SYSDATE);
SELECT ticket_id, employee_id FROM maintenance_ticket WHERE ticket_id = 999999001;
DELETE FROM employee WHERE employee_id = 999901;
PROMPT The ticket is still there, but employee_id is now empty:
SELECT ticket_id, employee_id FROM maintenance_ticket WHERE ticket_id = 999999001;

PROMPT ===== 3. NO ACTION: DRIVER to CHARGING_SESSION =====
PROMPT Driver 30828105 has charging history, so this delete must fail with ORA-02292:
DELETE FROM driver WHERE driver_id = 30828105;
SELECT COUNT(*) AS sessions_still_there FROM charging_session WHERE driver_id = 30828105;
PROMPT The failed delete also kept the driver_site rows: a statement works completely or not at all.
SELECT COUNT(*) AS driver_site_rows FROM driver_site WHERE driver_id = 30828105;

PROMPT ===== 4. Changing a key without ON UPDATE CASCADE =====
/* Oracle has no ON UPDATE CASCADE. Our keys are surrogate numbers with no meaning, so they never need to change.
   If one must change (for example, two records of the same driver are merged), we do it in one transaction:
   insert the new parent, point the children to it, then delete the old parent.
   If any step fails we roll back, so no child is ever without a parent. */
INSERT INTO driver (driver_id, platform_id, is_manager_vehicle, has_reported_zip, status)
SELECT 999999002, platform_id, is_manager_vehicle, has_reported_zip, status FROM driver WHERE driver_id = 30828105;
UPDATE charging_session SET driver_id = 999999002 WHERE driver_id = 30828105;
UPDATE driver_site      SET driver_id = 999999002 WHERE driver_id = 30828105;
DELETE FROM driver WHERE driver_id = 30828105;
SELECT COUNT(*) AS sessions_under_new_key FROM charging_session WHERE driver_id = 999999002;

ROLLBACK;
PROMPT After ROLLBACK everything is as before:
SELECT COUNT(*) AS drivers FROM driver;

PROMPT ===== Delete rule of every foreign key =====
COLUMN constraint_name FORMAT A34
COLUMN child FORMAT A20
COLUMN parent FORMAT A20
SELECT c.constraint_name, c.table_name AS child, p.table_name AS parent, c.delete_rule
FROM   user_constraints c JOIN user_constraints p ON p.constraint_name = c.r_constraint_name
WHERE  c.constraint_type = 'R' ORDER BY c.delete_rule, c.constraint_name;
