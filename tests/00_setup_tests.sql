/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 00_setup_tests.sql
   Purpose   : Create the table and helper procedures that record expected and actual results
   ========================================================== */
DROP TABLE IF EXISTS test_result PURGE;
CREATE TABLE test_result (
  test_id     NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_test_result_id NOT NULL CONSTRAINT pk_test_result PRIMARY KEY USING INDEX TABLESPACE evcharge_idx,
  subprogram  VARCHAR2(60 CHAR)  CONSTRAINT nn_test_result_subprogram NOT NULL,
  category    VARCHAR2(10 CHAR)  CONSTRAINT ck_test_result_category CHECK (category IN ('NORMAL','EDGE','INVALID','ROLLBACK')),
  description VARCHAR2(120 CHAR) CONSTRAINT nn_test_result_description NOT NULL,
  expected    VARCHAR2(200 CHAR),
  actual      VARCHAR2(400 CHAR),
  outcome     VARCHAR2(4 CHAR)   GENERATED ALWAYS AS (CASE WHEN actual LIKE expected || '%' THEN 'PASS' ELSE 'FAIL' END) VIRTUAL,
  run_at      DATE DEFAULT SYSDATE CONSTRAINT nn_test_result_run_at NOT NULL
) TABLESPACE evcharge_data;

-- AUTONOMOUS: the result is saved even though each test script ends with ROLLBACK.
CREATE OR REPLACE PROCEDURE prc_log_test (
  p_subprogram test_result.subprogram%TYPE, p_category test_result.category%TYPE, p_description test_result.description%TYPE,
  p_expected test_result.expected%TYPE, p_actual VARCHAR2
) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO test_result (subprogram, category, description, expected, actual)
  VALUES (p_subprogram, p_category, p_description, p_expected, SUBSTR(p_actual, 1, 400));
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;                                            -- a test that cannot be recorded must not stay hidden
END prc_log_test;
/
-- After Phase VI, changes are refused on weekdays. If that rule is installed, the tests ask for a
-- test date that is a normal Saturday, and switch it off again at the end.
CREATE OR REPLACE PROCEDURE prc_use_test_day (p_on IN BOOLEAN) IS
  v_installed PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_installed FROM user_objects WHERE object_name = 'PRC_SET_TEST_DATE' AND status = 'VALID';
  IF v_installed = 1 THEN
    EXECUTE IMMEDIATE 'BEGIN prc_set_test_date(:d); END;' USING CASE WHEN p_on THEN DATE '2026-12-19' END;
  END IF;
EXCEPTION
  WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('prc_use_test_day');
END prc_use_test_day;
/
SELECT name, type, line, text FROM user_errors;
