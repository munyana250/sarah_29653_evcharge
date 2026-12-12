# Screenshot checklist (to take yourself)

Each one must show your PDB name; date and time if possible. Run this first in the same window:
`SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER, SYSDATE FROM dual;`
Save them in `screenshots/`. Text output of every script is already in `screenshots/output/`.

## All phases
- [ ] `queries/00_verify_everything.sql`: the PASS list

## Phase I
- [ ] Finished diagram open in your draw.io account
- [ ] Published link open in an incognito window

## Phase III (required: EM Express is replaced by SQL Developer's DBA panel)
- [ ] Connection to the PDB as sarah_admin
- [ ] DBA panel: PDB name, user, and the tablespaces page
- [ ] Output of `05_verify.sql`

## Phase IV
- [ ] List of tables, and sample rows of CHARGING_SESSION
- [ ] `08_constraint_tests.sql`: the PASS lines with the Oracle errors
- [ ] `09_cascade_tests.sql`: CASCADE, SET NULL and NO ACTION
- [ ] `10_validation.sql`: row counts
- [ ] `queries/02_test_queries.sql` and `03_explain_plan.sql`

## Phase V
- [ ] `user_errors` with no rows
- [ ] `tests/06_show_results.sql`: the table, and 81 PASS
- [ ] `tests/04_test_transaction.sql`: before and after
- [ ] One analysis, for example `01_rank_sites.sql`

## Phase VI
- [ ] INSERT, UPDATE and DELETE refused on a weekday
- [ ] INSERT allowed on a weekend
- [ ] INSERT refused on a holiday
- [ ] Audit log with user names, ALLOWED and DENIED
- [ ] TKPROF files `trace/tkprof_*.txt`
- [ ] SQL injection attempt that fails
- [ ] evc_clerk blocked from a table

## Phase VII
- [x] Six screenshots of the app, in `innovation/screenshots/`
