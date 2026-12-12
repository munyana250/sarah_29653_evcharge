/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 01_create_audit_tables.sql
   Purpose   : Create the HOLIDAYS and AUDIT_LOG tables
   ========================================================== */
-- IF NOT EXISTS: running this again never destroys the audit history.
-- When the project is rebuilt on a weekday, the old trigger would refuse the holiday load. Script 05 creates it again.
DROP TRIGGER IF EXISTS trg_holidays_day_rule;

CREATE TABLE IF NOT EXISTS holidays (
  holiday_date DATE               CONSTRAINT pk_holidays PRIMARY KEY USING INDEX TABLESPACE evcharge_idx,
  holiday_name VARCHAR2(80 CHAR)  CONSTRAINT nn_holidays_name NOT NULL,
  is_confirmed CHAR(1)            CONSTRAINT nn_holidays_confirmed NOT NULL,   -- Y = official government list
  source       VARCHAR2(200 CHAR) CONSTRAINT nn_holidays_source NOT NULL,
  CONSTRAINT ck_holidays_date      CHECK (holiday_date = TRUNC(holiday_date)),  -- no time part, so dates compare correctly
  CONSTRAINT ck_holidays_confirmed CHECK (is_confirmed IN ('Y','N'))
) TABLESPACE evcharge_data;

CREATE TABLE IF NOT EXISTS audit_log (
  audit_id      NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_audit_log_id NOT NULL CONSTRAINT pk_audit_log PRIMARY KEY USING INDEX TABLESPACE evcharge_idx,
  db_user       VARCHAR2(128 CHAR) CONSTRAINT nn_audit_log_user      NOT NULL,
  logged_at     TIMESTAMP          CONSTRAINT nn_audit_log_logged_at NOT NULL,  -- the real time, always
  rule_date     DATE               CONSTRAINT nn_audit_log_rule_date NOT NULL,  -- the date the rule was checked against
  table_name    VARCHAR2(128 CHAR) CONSTRAINT nn_audit_log_table     NOT NULL,
  operation     VARCHAR2(10 CHAR)  CONSTRAINT nn_audit_log_operation NOT NULL,
  result        VARCHAR2(10 CHAR)  CONSTRAINT nn_audit_log_result    NOT NULL,
  rows_affected NUMBER(10),                                                      -- known only by the compound trigger
  message       VARCHAR2(400 CHAR),
  program       VARCHAR2(128 CHAR),
  CONSTRAINT ck_audit_log_operation CHECK (operation IN ('INSERT','UPDATE','DELETE','CONFIG')),
  CONSTRAINT ck_audit_log_result    CHECK (result IN ('ALLOWED','DENIED'))
) TABLESPACE evcharge_data;
CREATE INDEX IF NOT EXISTS idx_audit_log_result_logged_at ON audit_log (result, logged_at) TABLESPACE evcharge_idx;
SELECT table_name FROM user_tables WHERE table_name IN ('HOLIDAYS','AUDIT_LOG');
