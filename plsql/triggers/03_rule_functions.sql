/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 03_rule_functions.sql
   Purpose   : Functions that decide whether changes are allowed on a day
   ========================================================== */
-- The date used by the rule. Normally today in Kigali. For tests, an administrator can set another date
-- (prc_set_test_date), so we never need to change the computer's clock or wait for a weekend.
CREATE OR REPLACE FUNCTION fn_business_date RETURN DATE
IS
  v_test_date app_config.config_value%TYPE;
BEGIN
  SELECT MAX(config_value) INTO v_test_date FROM app_config WHERE config_key = 'TEST_DATE';   -- MAX: NULL if not set
  RETURN NVL(TO_DATE(v_test_date, 'YYYY-MM-DD'), TRUNC(fn_now));
EXCEPTION
  WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('fn_business_date');
END fn_business_date;
/
-- Is p_date a public holiday of the month that follows p_reference_date?
CREATE OR REPLACE FUNCTION fn_is_upcoming_holiday (
  p_date           IN DATE,
  p_reference_date IN DATE
) RETURN VARCHAR2
IS
  -- TRUNC(...,'MM') = first day of this month. ADD_MONTHS(...,1) = first day of next month.
  -- ADD_MONTHS also changes the year: December 2026 gives 1 January 2027.
  v_from  DATE := ADD_MONTHS(TRUNC(p_reference_date, 'MM'), 1);
  v_to    DATE := LAST_DAY(v_from);
  v_count PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM holidays
  WHERE  holiday_date = TRUNC(p_date) AND holiday_date BETWEEN v_from AND v_to;
  RETURN CASE WHEN v_count > 0 THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('fn_is_upcoming_holiday');
END fn_is_upcoming_holiday;
/
/* The rule itself. Returns HOLIDAY, WEEKDAY or ALLOWED.
   "Holidays of the upcoming month" are planned one month before. When the day arrives, its own month is the month
   that was "upcoming" in the previous month. So the reference date is one month before p_date.
   A literal test against today's next month would be wrong: today is never in next month, so no holiday would
   ever be refused. */
CREATE OR REPLACE FUNCTION fn_check_day (
  p_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_date DATE := NVL(TRUNC(p_date), fn_business_date);
BEGIN
  IF fn_is_upcoming_holiday(v_date, ADD_MONTHS(v_date, -1)) = 'Y' THEN
    RETURN 'HOLIDAY';
  ELSIF TO_CHAR(v_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') NOT IN ('SAT', 'SUN') THEN   -- same result in every language
    RETURN 'WEEKDAY';
  END IF;
  RETURN 'ALLOWED';
EXCEPTION
  WHEN OTHERS THEN pkg_errors.prc_raise_unexpected('fn_check_day');
END fn_check_day;
/
-- For planning: holidays of the month after the business date
CREATE OR REPLACE VIEW vw_upcoming_holidays AS
SELECT holiday_date, TO_CHAR(holiday_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name, holiday_name, is_confirmed
FROM   holidays WHERE fn_is_upcoming_holiday(holiday_date, fn_business_date) = 'Y'
WITH READ ONLY CONSTRAINT ro_vw_upcoming_holidays;

SELECT name, type, line, text FROM user_errors;
SELECT object_name, object_type FROM user_objects WHERE status = 'INVALID';
