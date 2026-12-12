/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_load_holidays.sql
   Purpose   : Load Rwandan public holidays for 2026 and 2027
   ========================================================== */
/* 2026: official list, https://www.gov.rw/holidays (read 2026-12-12). It does not list the Islamic holidays.
   2027: not yet on gov.rw. Dates from https://www.officeholidays.com/countries/rwanda/2027, so is_confirmed = 'N'.
         Check them again when the government publishes the list. */
MERGE INTO holidays h
USING (
  SELECT DATE '2026-01-01' AS d, 'New Year''s Day' AS n, 'Y' AS c FROM dual UNION ALL
  SELECT DATE '2026-02-02', 'National Heroes Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-04-03', 'Good Friday', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-04-06', 'Easter Monday', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-04-07', 'Genocide against the Tutsi Memorial Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-05-01', 'Labor Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-07-01', 'Independence Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-07-04', 'Liberation Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-08-01', 'Umuganura Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-08-15', 'Assumption Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-12-25', 'Christmas Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2026-12-26', 'Boxing Day', 'Y' FROM dual UNION ALL
  SELECT DATE '2027-01-01', 'New Year''s Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-01-02', 'New Year Holiday', 'N' FROM dual UNION ALL
  SELECT DATE '2027-02-01', 'National Heroes Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-03-09', 'Eid al-Fitr', 'N' FROM dual UNION ALL
  SELECT DATE '2027-03-26', 'Good Friday', 'N' FROM dual UNION ALL
  SELECT DATE '2027-03-29', 'Easter Monday', 'N' FROM dual UNION ALL
  SELECT DATE '2027-04-07', 'Genocide against the Tutsi Memorial Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-05-01', 'Labor Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-05-16', 'Eid al-Adha', 'N' FROM dual UNION ALL
  SELECT DATE '2027-07-01', 'Independence Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-07-04', 'Liberation Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-07-05', 'Liberation Day (in lieu)', 'N' FROM dual UNION ALL
  SELECT DATE '2027-08-06', 'Umuganura Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-08-15', 'Assumption Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-08-16', 'Assumption Day (in lieu)', 'N' FROM dual UNION ALL
  SELECT DATE '2027-12-25', 'Christmas Day', 'N' FROM dual UNION ALL
  SELECT DATE '2027-12-26', 'Boxing Day', 'N' FROM dual
) x ON (h.holiday_date = x.d)
WHEN NOT MATCHED THEN INSERT (holiday_date, holiday_name, is_confirmed, source)
VALUES (x.d, x.n, x.c, CASE x.c WHEN 'Y' THEN 'https://www.gov.rw/holidays' ELSE 'https://www.officeholidays.com/countries/rwanda/2027' END);
COMMIT;
COLUMN holiday_name FORMAT A42
SELECT EXTRACT(YEAR FROM holiday_date) AS year, is_confirmed, COUNT(*) AS holidays FROM holidays GROUP BY EXTRACT(YEAR FROM holiday_date), is_confirmed;
PROMPT Holidays on a weekend: the only days where the holiday rule adds something to the weekday rule
SELECT TO_CHAR(holiday_date,'YYYY-MM-DD DY','NLS_DATE_LANGUAGE=ENGLISH') AS day, holiday_name FROM holidays
WHERE  TO_CHAR(holiday_date,'DY','NLS_DATE_LANGUAGE=ENGLISH') IN ('SAT','SUN') ORDER BY holiday_date;
