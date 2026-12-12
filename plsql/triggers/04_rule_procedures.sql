/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 04_rule_procedures.sql
   Purpose   : Audit logging, rule enforcement and the test date
   ========================================================== */
-- AUTONOMOUS_TRANSACTION: this procedure has its own transaction. Its COMMIT saves only the audit row, so a
-- DENIED row stays even when the refused change is rolled back.
CREATE OR REPLACE PROCEDURE prc_log_audit (
  p_table     IN audit_log.table_name%TYPE,
  p_operation IN audit_log.operation%TYPE,
  p_result    IN audit_log.result%TYPE,
  p_rows      IN audit_log.rows_affected%TYPE DEFAULT NULL,
  p_message   IN audit_log.message%TYPE       DEFAULT NULL
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO audit_log (db_user, logged_at, rule_date, table_name, operation, result, rows_affected, message, program)
  VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'),     -- the person who logged in, not the owner of this code
          CAST(SYSTIMESTAMP AT TIME ZONE fn_config_value('BUSINESS_TZ') AS TIMESTAMP),
          fn_business_date, p_table, p_operation, p_result, p_rows, p_message, SYS_CONTEXT('USERENV', 'MODULE'));
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    pkg_errors.prc_raise_unexpected('prc_log_audit');  -- if we cannot write the audit, the change must not happen
END prc_log_audit;
/
/* Called by every trigger.
   WHO: the rule is about EMPLOYEES. Every database user is treated as an employee, including sarah_admin.
   The one exception is EVC_CHANNEL, the automatic account of stations and drivers: cars must be able to charge
   on a Monday. The default is the strict side, so a new user can never escape the rule by accident. */
CREATE OR REPLACE PROCEDURE prc_enforce_day_rule (
  p_table       IN audit_log.table_name%TYPE,
  p_operation   IN audit_log.operation%TYPE,
  p_log_allowed IN BOOLEAN DEFAULT TRUE               -- FALSE when the caller logs the success itself
)
IS
  v_day     VARCHAR2(10);
  v_date    DATE := fn_business_date;
  v_message audit_log.message%TYPE;
  e_day_not_allowed EXCEPTION;
BEGIN
  IF SYS_CONTEXT('USERENV', 'SESSION_USER') = fn_config_value('SELF_SERVICE_USER') THEN
    IF p_log_allowed THEN
      prc_log_audit(p_table, p_operation, 'ALLOWED', p_message => 'Self-service channel, not an employee');
    END IF;
    RETURN;
  END IF;

  v_day := fn_check_day(v_date);
  IF v_day <> 'ALLOWED' THEN
    v_message := 'Employees cannot ' || p_operation || ' on ' || p_table || ' today, '
                 || TO_CHAR(v_date, 'fmDay DD Month YYYY', 'NLS_DATE_LANGUAGE=ENGLISH')
                 || CASE v_day WHEN 'HOLIDAY' THEN ', because it is a public holiday.' ELSE ', because it is a weekday.' END
                 || ' Changes are allowed on weekends that are not holidays.';
    RAISE e_day_not_allowed;
  END IF;
  IF p_log_allowed THEN
    prc_log_audit(p_table, p_operation, 'ALLOWED');
  END IF;
EXCEPTION
  WHEN e_day_not_allowed THEN
    prc_log_audit(p_table, p_operation, 'DENIED', p_message => v_message);
    RAISE_APPLICATION_ERROR(pkg_errors.c_day_not_allowed, v_message);
  WHEN OTHERS THEN
    pkg_errors.prc_raise_unexpected('prc_enforce_day_rule');
END prc_enforce_day_rule;
/
/* FOR TESTS ONLY. Sets the date used by the rule; NULL returns to the real date.
   Only sarah_admin can run it: no other user receives EXECUTE. Each use is written to the audit log.
   Autonomous, so a ROLLBACK in a test cannot leave the date half-changed. */
CREATE OR REPLACE PROCEDURE prc_set_test_date (p_date IN DATE)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  DELETE FROM app_config WHERE config_key = 'TEST_DATE';
  IF p_date IS NOT NULL THEN
    INSERT INTO app_config (config_key, config_value, description)
    VALUES ('TEST_DATE', TO_CHAR(p_date, 'YYYY-MM-DD'), 'TEMPORARY: date used by the day rule during tests');
  END IF;
  COMMIT;
  prc_log_audit('APP_CONFIG', 'CONFIG', 'ALLOWED',
                p_message => 'Test date ' || NVL(TO_CHAR(p_date, 'YYYY-MM-DD'), 'switched off'));
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    pkg_errors.prc_raise_unexpected('prc_set_test_date');
END prc_set_test_date;
/
MERGE INTO app_config c
USING (SELECT 'SELF_SERVICE_USER' AS k FROM dual) x ON (c.config_key = x.k)
WHEN NOT MATCHED THEN INSERT (config_key, config_value, description)
VALUES ('SELF_SERVICE_USER', 'EVC_CHANNEL', 'Automatic account of stations and drivers. The employee day rule does not apply to it');
COMMIT;

SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
