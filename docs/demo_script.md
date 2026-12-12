# Live Demo Script (about 8 minutes)

## Before you start
```bash
docker start oracle-free
scripts/run_sql.sh database/setup/05_verify.sql          # is the database up?
.venv/bin/streamlit run innovation/app.py --server.address localhost
```
Connect SQL Developer to the PDB as `sarah_admin`, and switch on DBMS Output.

## 1. Repository (30 s)
Open the README on GitHub. Show the ERD and "How to run".

## 2. Connect and show the PDB
```sql
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER, SYSDATE FROM dual;
```

## 3. One function and one procedure
```sql
EXEC prc_set_test_date(DATE '2026-12-19')      -- a Saturday, so changes are allowed
SELECT fn_session_cost(4228788) AS cost_rwf FROM dual;       -- 0.58 USD = 856 RWF

SET SERVEROUTPUT ON
DECLARE
  v_session NUMBER; v_cost NUMBER; v_invoice NUMBER;
BEGIN
  prc_start_session(30828105, 632920, v_session);
  prc_end_session(v_session, 10, NULL, v_cost, v_invoice);
  DBMS_OUTPUT.PUT_LINE('Session ' || v_session || ', cost ' || v_cost || ', invoice ' || v_invoice);
END;
/
SELECT * FROM charging_session ORDER BY session_id DESC FETCH FIRST 1 ROW ONLY;
SELECT * FROM invoice ORDER BY invoice_id DESC FETCH FIRST 1 ROW ONLY;
ROLLBACK;      -- or COMMIT to keep it
```
Cost: 2,500 RWF, or 3,000 RWF if you run it between 17:00 and 23:00 (peak). Explain this before they ask.

## 4. A refused change and the audit log
```sql
EXEC prc_set_test_date(DATE '2026-12-16')      -- a Wednesday
UPDATE tariff SET price_per_kwh_rwf = 1;       -- ORA-20100
SELECT db_user, table_name, operation, result, message FROM audit_log ORDER BY audit_id DESC FETCH FIRST 1 ROW ONLY;
EXEC prc_set_test_date(DATE '2026-12-26')      -- a Saturday, but Boxing Day
DELETE FROM payment;                           -- ORA-20100, public holiday
```
On a real weekday, you can do this without a test date.

## 5. The app
Set the Wednesday again: `EXEC prc_set_test_date(DATE '2026-12-16')`. Then follow "Live demo" in `innovation/README.md`.

## 6. Pipeline and questions
Show slide 9. **Last step, do not forget:** `EXEC prc_set_test_date(NULL)`

## If they ask you to change something
| Request | What to do |
|---|---|
| Change the peak price | Insert a new TARIFF row with a new `effective_from`. Do not edit the old one: old invoices used it |
| Make peak start at 18:00 | `UPDATE app_config SET config_value = '18' WHERE config_key = 'PEAK_START_HOUR';` No code changes |
| Add a holiday | `INSERT INTO holidays VALUES (DATE '2027-01-09', 'Test holiday', 'N', 'demo');` then `SELECT fn_check_day(DATE '2027-01-09') FROM dual;` |
| Protect one more table | Copy one trigger in `05_simple_triggers.sql` and change the two names |
| Show a constraint working | Run one line of `database/tests/08_constraint_tests.sql` |
| Show a rollback | `tests/04_test_transaction.sql` |
