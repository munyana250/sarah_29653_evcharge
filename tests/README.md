# Tests

Results: `screenshots/output/06_show_results.txt`, with one row per test: expected, actual, PASS or FAIL. **120 of 120 pass.**
The table `TEST_RESULT` keeps them in the database. Every script ends with ROLLBACK, so no test data stays.

| Script | What it tests |
|---|---|
| 00_setup_tests.sql | Creates the result table and helpers |
| 01_test_functions.sql | Every function |
| 02_test_procedures.sql | Every procedure |
| 03_test_package.sql | Back-office part of the package; a private procedure cannot be called |
| 04_test_transaction.sql | A failure in the last step undoes all earlier steps |
| 05_test_bulk_speed.sql | Row by row against bulk |
| 11_test_remaining.sql | The day rule on all 13 tables; the audit, the error handler and the staff package. Runs before 07 |
| 07_test_day_rule.sql | Weekday, weekend, holiday, end of year, audit log |
| 08_test_privileges.sql | As `evc_clerk`: what is blocked |
| 09_test_sql_injection.sql | The attack works on unsafe code and fails on our code |
| 10_test_self_service.sql | As `evc_channel`: a driver can charge on a weekday |
| 06_show_results.sql | Shows the results, and checks that no subprogram misses a normal, edge or invalid test. Run it last |

## Testing questions
1. **Normal inputs:** all succeed (category NORMAL).
2. **Edge cases:** 16:59, 17:00 and 23:00 for the peak price; 0 kWh; 150.001 kWh; paying exactly the balance; a failed
   payment; a driver who already has an open session; 31 December and 1 January for the holiday window.
3. **Invalid inputs:** each one gives its own error number between -20001 and -20101, shown in the results.
4. **Recording:** `prc_log_test` saves expected and actual in its own transaction, so the record survives the ROLLBACK.
5. **Failure half-way:** script 04 makes the invoice step of `prc_end_session` fail. Session, station, tickets and invoices
   are the same before and after.

**Something the tests taught us:** 117 attempts gave 119 audit rows. Deleting from DRIVER or SITE cascades to DRIVER_SITE, and the trigger of
DRIVER_SITE logs that as well.

**A mistake the tests found:** a payment of 10.5 RWF was accepted as 11. The parameter type came from a whole-number column, so
Oracle rounded the value before our check. The parameter is now a plain `NUMBER` (test 41).
