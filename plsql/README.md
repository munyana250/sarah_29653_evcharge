# PL/SQL: design questions and answers

Run order: the number at the start of each file name, across all folders (01 to 12). Phase VI files are in `triggers/`.

| No. | Object | Type | Task it solves |
|---|---|---|---|
| 01 | pkg_errors | Package | One list of error numbers; turns unexpected errors into clear messages |
| 02 | fn_config_value | Function, lookup | Reads a setting |
| 03 | fn_now | Function, helper | Current time in Kigali |
| 04 | fn_active_tariff | Function, lookup | Finds the price valid at a moment |
| 05 | fn_session_cost | Function, calculation | Cost of a session in RWF |
| 06 | fn_invoice_balance | Function, calculation | Amount still to pay |
| 07 | fn_is_station_available | Function, validation | Y or N: can a driver plug in? |
| 08 | prc_generate_invoice | Procedure (IN, OUT) | Creates the bill |
| 09 | prc_start_session | Procedure (IN, OUT) | Opens a session |
| 10 | prc_end_session | Procedure (IN, OUT) | Closes a session, frees the station, reports a fault, bills |
| 11 | prc_record_payment | Procedure (IN, IN OUT) | Records a payment; the amount goes in, the balance comes out |
| 12 | pkg_charging | Package | The staff's single door, plus bulk billing, overdue, reconciliation, tickets |

## Design questions

**1. Which problem does each one solve, and why in the database?**
See the table above. The logic is in the database because more than one program uses it: the web app, SQL Developer, and the
automatic station account. If the rule "a station serves one car" lived in the web app, someone using SQL Developer could
break it. In the database nobody can go around it.

**2. How will the code keep working if a column changes?**
Parameters and variables use `%TYPE` and `%ROWTYPE`, for example `p_session_id charging_session.session_id%TYPE`. If the
column becomes larger, the code follows after recompiling. There is one exception, on purpose: the amount in
`prc_record_payment` is a plain `NUMBER`. The column is `NUMBER(12)`, so an anchored parameter silently changed 10.5 into 11
before our check. Test 41 found this.

**3. Which values might change, and how do we avoid writing them in the code?**
Exchange rate, peak hours, days to pay, maximum energy, time zone: all in `APP_CONFIG`. Prices: in `TARIFF`, with dates.
Error numbers: named constants in `pkg_errors`. The batch size is the constant `c_batch_size`.

**4. Which errors can each subprogram raise, and what does the user see?**

| Subprogram | Oracle error or situation | Message number |
|---|---|---|
| fn_config_value | NO_DATA_FOUND | -20001 Setting is missing |
| fn_active_tariff | NO_DATA_FOUND | -20002 No tariff is valid on this date |
| fn_session_cost | NO_DATA_FOUND; session open | -20003; -20006 |
| fn_invoice_balance | NO_DATA_FOUND | -20008 Invoice does not exist |
| fn_is_station_available | NO_DATA_FOUND | none: returns N |
| prc_generate_invoice | DUP_VAL_ON_INDEX | -20010 Session already has an invoice |
| prc_start_session | station not ready; NO_DATA_FOUND; suspended; DUP_VAL_ON_INDEX | -20004; -20005 |
| prc_end_session | NO_DATA_FOUND; not open; bad energy | -20003; -20006; -20007 |
| prc_record_payment | NO_DATA_FOUND; bad amount or method; DUP_VAL_ON_INDEX | -20008; -20009 |
| pkg_charging | bad period; ticket missing; ORA-02291 | -20011; -20012; -20101 |
| all | any other error (WHEN OTHERS) | -20099, with the name of the subprogram |

**5. Where does COMMIT happen?**
In the calling program, never inside the business procedures. Only the caller knows when the whole job is finished: it may
start, end and pay a session as one unit. If a procedure committed, the caller could not undo it. The procedures use
`SAVEPOINT`, so a failed procedure undoes only its own work. Exceptions: the audit and test-date procedures commit, because
they run in their own autonomous transaction.

**6. What does each window-function result tell the business?**
See `analytics/README.md`.

**7. How do we prove that everything compiled?**
Each script ends with a query on `USER_ERRORS` and one on `USER_OBJECTS` with status INVALID. Both return no rows. The
output is in `screenshots/output/`.

**8. Which naming convention, and why?**
`prc_` procedure, `fn_` function, `pkg_` package, `trg_` trigger, `cur_` cursor, `e_` exception, `p_` parameter,
`v_` variable, `c_` constant, `sp_` savepoint. A reader knows what a name is without searching. It also avoids a real bug:
in `WHERE session_id = session_id` both sides are the column, so every row matches. `WHERE session_id = p_session_id` is clear.

## Why both standalone procedures and a package?
The automatic station account needs three actions only, so it gets EXECUTE on three standalone procedures. Staff get the
package, which calls the same procedures and adds back-office work. Each rule is still written once.
**Private in the package:** `prc_check_period` and `prc_save_batch`. Nobody outside needs them. Calling one gives PLS-00302.

## Cursor and bulk processing
Monthly billing handles many rows, so `prc_run_billing` uses the explicit cursor `cur_unbilled` with `BULK COLLECT LIMIT 100`
and `FORALL`. Our measurement (`tests/05_test_bulk_speed.sql`, 33,950 inserts): about 190 ms row by row and 20 ms in bulk.
For one session, a normal statement is simpler and just as fast.
