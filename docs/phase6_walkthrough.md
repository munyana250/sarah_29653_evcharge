# Phase VI Walkthrough: triggers, audit, security, trace

**Built:** `plsql/triggers/01` to `08`, `trace/`, `docs/phase6_report.pdf`. **Run:** step 6 of the README, then `trace/run_tkprof.sh`.

**How one change is checked**
1. Someone changes a table. The statement trigger fires before any row changes.
2. `prc_enforce_day_rule` asks `fn_check_day`, which uses `fn_business_date`.
3. Allowed: an ALLOWED row is written and the change continues. Refused: a DENIED row is written, then ORA-20100 cancels the change.

## Likely defence questions
**Why not write SYSDATE in the trigger?** Then we could test weekends only on weekends.

**Can an employee set the test date?** No. Only sarah_admin can run the procedure, and each use is in the audit log.

**Your rule says employees. Why is evc_channel free?** It is a machine account. Drivers must be able to charge on Monday. All other users count as employees, also sarah_admin.

**What is an autonomous transaction?** A separate transaction inside another one. Its COMMIT does not touch the main one.

**Why NLS_DATE_LANGUAGE=ENGLISH?** In a French session, DY gives "SAM." instead of "SAT", and the rule would be wrong.

**What is a mutating table?** A row trigger may not read the table that is changing (ORA-04091). In AFTER STATEMENT it is allowed.

**Can triggers be avoided?** TRUNCATE and disabling a trigger need powers that only the owner has. Staff have no table privileges at all.

**Definer's rights?** The package runs with the rights of its owner, so the clerk needs EXECUTE only. `SESSION_USER` still gives the clerk's name for the audit log.
