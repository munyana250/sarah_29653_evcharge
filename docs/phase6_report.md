# Phase VI Report: Triggers, Auditing, Security and Tracing

**Sarah Munyana · 29653 · Group wed** · PDB `wed_29653_sarah_evcharge_db` · EV Charging Financial and Operations Management System

**The rule:** employees cannot INSERT, UPDATE or DELETE on weekdays (Monday to Friday) or on public holidays of the upcoming
month. It is enforced on 13 tables: 12 with a simple trigger and PAYMENT with a compound trigger.

## Q1. Holidays: which holidays belong to "the upcoming month"?

`fn_is_upcoming_holiday` builds a window from a reference date:

- start: `ADD_MONTHS(TRUNC(reference, 'MM'), 1)`, the first day of the next month;
- end: `LAST_DAY(start)`, its last day.

| Reference date | Window | Why it is correct |
|---|---|---|
| 12 December 2026 | 1 to 31 January 2027 | ADD_MONTHS also changes the year |
| 31 December 2026 | 1 to 31 January 2027 | Still January, until midnight |
| 1 January 2027 | 1 to 28 February 2027 | The window moves by itself on the first day of a month |
| 31 March 2027 | 1 to 30 April 2027 | TRUNC goes to the first day before adding a month, so month length is no problem |

**How we read the rule.** "Upcoming month" is a planning idea: in December we plan the holidays of January. When 2 January
arrives, the block must work on that day. So for a date *d* the function uses the month before *d* as its reference. If we
compared today with *today's* next month, no holiday would ever be refused, because today is never in next month. The view
`vw_upcoming_holidays` shows staff the holidays of next month.

The 2026 holidays come from gov.rw. The 2027 list was not published there yet, so those 17 dates come from another calendar
and are marked `is_confirmed = 'N'`.

## Q2. Triggers: why a compound trigger?

On PAYMENT we need three moments of one statement, with shared variables: check the day **before the statement**, collect
the invoices **after each row**, and check that no invoice is overpaid **after the statement**.

With only simple triggers there are two problems. A row trigger that reads PAYMENT while PAYMENT is changing fails with
**ORA-04091 (mutating table)**. And separate triggers cannot share variables without an extra package. The compound trigger
also gives one audit row with the number of rows, instead of one audit row per payment: billing 379 sessions writes 4 payment
audit rows (one per batch), not 379.

The other 12 tables only need one question, "is today allowed?", so a simple statement-level trigger is enough.

## Q3. Auditing: how is a denied attempt saved?

`prc_log_audit` uses `PRAGMA AUTONOMOUS_TRANSACTION`. It has its own transaction, and its COMMIT saves only the audit row.
After that the trigger raises ORA-20100 and Oracle cancels the change. The test proves it: nine attempts were all rolled back,
and nine audit rows remained. If the audit row cannot be written, the change is refused too.

One limit: an ALLOWED row means "this attempt was accepted". If the user rolls back later, the row stays. That is correct for
a log of attempts.

A delete can also give two audit rows: deleting a driver cascades to DRIVER_SITE, and the trigger of that table logs its part.

## Q4. Performance: what does TKPROF show?

Transaction A: one driver starts, ends and pays one session. Transaction B: bulk billing of 379 sessions.
The numbers are the totals for recursive statements, which is all the SQL inside our PL/SQL. Files: `trace/tkprof_*.txt`.

| | A: single session | B: bulk billing |
|---|---|---|
| Parse count | 26 | 11 |
| Execute count | 121 | 1,622 |
| Fetch count | 94 | 1,600 |
| Rows handled | 109 | 2,741 |
| Elapsed time (s) | 0.01 | 0.04 |
| Executions per session billed | 121 | about 4.3 |

- **Parse:** B parses fewer statements, although it does much more work. Each statement is parsed once and executed many times.
- **Execute:** FORALL inserted 379 invoices with **4** executions, and 379 payments with 4 more. Row by row, it would be 758.
- **What is slow in B:** three statements run 379 times each, once per session. They come from `fn_session_cost`, called for every
  row of the cursor, and from the balance check in the compound trigger.
- **What surprised us in A:** 48 of 121 executions only read a setting from `APP_CONFIG`.

**What we would change:** add `RESULT_CACHE` to `fn_config_value`, so a setting is read once; and for very large runs, calculate
the cost in the cursor with a join instead of calling a function per row. We did not do it now: both transactions finish in
hundredths of a second, and one function keeps the price rule in one place.

## Q5. Access control: who can do what?

| User | Role | Can | Cannot |
|---|---|---|---|
| sarah_admin | DBA in this PDB | Everything, including the test date. The day rule applies to this user too | – |
| evc_clerk (staff) | evc_employee_role | Run `pkg_charging` and the search; read 5 views | Touch any table, set the test date, read the audit log |
| evc_channel (stations, drivers) | evc_channel_role | Start, end and pay a session, every day | Back-office work, reports |
| evc_analyst | evc_analyst_role | Read reports and the audit log | Change anything |

No role has a privilege on a business table. Staff can change data only through PL/SQL, where the rules are. When the clerk
tries `SELECT` on PAYMENT, Oracle answers ORA-00942: the table does not even seem to exist.

**Why is evc_channel free from the day rule?** The rule is about employees. This account is a machine, and drivers must be able to
charge on a Monday. Every other user is treated as an employee, so a new account can never escape the rule by accident.

**Limit we know:** a DBA can disable a trigger. In a real company the owner of the tables would not be used for daily work.

**One table is outside the rule:** APP_CONFIG. The test date is stored there, so a trigger on it would stop us from switching the test
date off on a weekday. No role has access to it, and each change of the test date is logged.

## Q6. SQL injection

**Where:** only where text is joined into dynamic SQL. Static SQL in PL/SQL always uses bind variables. We have one dynamic
statement, in `prc_search_sessions`, because the user chooses the sort column.

**How we tested:** we wrote an unsafe function that joins text, attacked it, and then attacked the safe code with the same text.

| Attack text | Unsafe function | Safe code |
|---|---|---|
| `web' OR '1'='1` | 3,395 rows instead of 6 | 0 rows |
| `x' MINUS SELECT 0 FROM dual UNION SELECT SUM(amount_rwf) …` | 592,674: the total of all invoices | 0 rows |
| `(SELECT MAX(db_username) …)` as sort column | – | ORA-20101 |

**How we prevent it:** values go in as bind variables (`USING`), so they are always data. A column name cannot be a bind
variable, so it must be in our own list and pass `DBMS_ASSERT.SIMPLE_SQL_NAME`. The unsafe function is deleted after the test.

## Q7. Testing a rule that depends on the date

The rule never reads SYSDATE directly. It calls `fn_business_date`, which returns a test date from `APP_CONFIG` if one is set, and
otherwise today's date in Kigali. `prc_set_test_date` sets it. Only sarah_admin can run it, and each use is written to the audit log.

| Test date | Operation | Expected | Result |
|---|---|---|---|
| Wed 16 Dec 2026 | INSERT, UPDATE, DELETE | Denied | ORA-20100, three times |
| Fri 18 Dec 2026 | INSERT | Denied | ORA-20100 |
| Sat 19 and Sun 20 Dec 2026 | INSERT | Allowed | Allowed |
| Sat 26 Dec 2026, Boxing Day | INSERT | Denied | ORA-20100, public holiday |
| Sat 2 Jan 2027, holiday | INSERT | Denied | ORA-20100, public holiday |

**All protected tables:** on the Wednesday and on the holiday, INSERT, UPDATE and DELETE were tried on each of the 13 tables: 39 of 39
were refused both times. On the normal Saturday, all 39 were allowed (`tests/11_test_remaining.sql`).

Message shown to the user: *"Employees cannot INSERT on SITE today, Saturday 26 December 2026, because it is a public holiday.
Changes are allowed on weekends that are not holidays."*

## Evidence

Weekday, weekend and holiday:

![Weekday, weekend and holiday:](../screenshots/phase6_01_day_rule.png)

Audit log with the user names:

![Audit log with the user names:](../screenshots/phase6_02_audit_log.png)

TKPROF totals of both transactions:

![TKPROF totals of both transactions:](../screenshots/phase6_05_tkprof.png)

SQL injection:

![SQL injection:](../screenshots/phase6_03_sql_injection.png)

The clerk is blocked:

![The clerk is blocked:](../screenshots/phase6_04_clerk_blocked.png)

The web app refuses an employee on a Wednesday:

![The web app refuses an employee on a Wednesday:](../innovation/screenshots/02_employee_denied_weekday.png)

All screenshots are in `screenshots/`, and the text outputs in `screenshots/output/`.

## Q8. Feedback

**What worked well.** Putting the rule in one procedure. All 13 triggers call `prc_enforce_day_rule`, so a correction is made once and
every table follows. The autonomous transaction also did exactly what we needed: the change is cancelled and the DENIED row is still there. And the
web app did not need a single line about weekdays, because the database already says no.

**What was difficult.** The hardest part was not the triggers. It was configuring Oracle in Docker and getting every tool connected to it.
The database was healthy, but the login failed because of a wrong username, and VS Code opened the SQL files in an extension made for another
database. We solved it by checking one layer at a time: container, port, PDB, username, password. It matters in this phase
too, because the tests need several users (administrator, clerk, station account), and each one needs a working connection.

In the rules themselves, the sentence "public holidays of the upcoming month" took more thinking than the code. Taken literally it never blocks
anything, because today is never in next month. We had to choose a meaning, explain it, and test the end of December carefully.

The audit log also gave a surprise. 117 attempts produced 119 rows, and at first that looked like a bug. It was not: deleting from DRIVER or
SITE also deletes from DRIVER_SITE, and that table has its own trigger.

**What we would improve with more time.**
- Read each setting once. In one charging session, 48 of 121 executions only read APP_CONFIG.
- Replace the 2027 holidays with the official list when the government publishes it. Today they are marked as not confirmed.
- Stop using the owner of the tables for daily work, because a DBA can switch a trigger off.
- Send a message to the manager when many attempts are refused on one day, instead of waiting for someone to open the log.
