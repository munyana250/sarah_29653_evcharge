# Screenshots

Results from the PDB `wed_29653_sarah_evcharge_db`. Each picture shows the command and its full output in the terminal.
The same outputs are saved as text in [output/](output/). Screenshots of the app are in [innovation/screenshots/](../innovation/screenshots/).

## All phases

**Every safe script, checked with one command**

![Every safe script, checked with one command](all_01_verify_everything.png)

**One script that checks phases III to VI**

![One script that checks phases III to VI](all_02_one_click_check.png)

## Phase I

**The published diagram, opened without signing in**

![The published diagram, opened without signing in](phase1_01_published_diagram.png)

## Phase III

**PDB, admin user, tablespaces, quotas and archive log mode**

![PDB, admin user, tablespaces, quotas and archive log mode](phase3_01_verify_pdb.png)

**The tablespaces, with the PDB, the user and the time**

![Tablespaces](phase3_02_tablespaces.png)

## Phase IV

**Tables with row counts, and sample rows**

![Tables with row counts, and sample rows](phase4_01_tables_and_data.png)

**One rejected change per constraint type, and the status of all constraints**

![One rejected change per constraint type, and the status of all constraints](phase4_02_constraint_tests.png)

**CASCADE, SET NULL and NO ACTION**

![CASCADE, SET NULL and NO ACTION](phase4_03_delete_rules.png)

**Row counts, orphans and constraint status**

![Row counts, orphans and constraint status](phase4_04_validation.png)

**Joins, GROUP BY, subqueries and views**

![Joins, GROUP BY, subqueries and views](phase4_05_queries_and_views.png)

**Execution plan before and after the index**

![Execution plan before and after the index](phase4_06_explain_plan.png)

## Phase V

**No compilation errors, and the code of one procedure**

![No compilation errors, and the code of one procedure](phase5_01_compiled_objects.png)

**All 120 tests: expected against actual**

![All 120 tests: expected against actual](phase5_02_test_results.png)

**A transaction that fails part-way changes nothing**

![A transaction that fails part-way changes nothing](phase5_03_rollback_test.png)

**Sites ranked by income**

![Sites ranked by income](phase5_04_window_function.png)

## Phase VI

**INSERT, UPDATE and DELETE denied on a weekday; INSERT allowed on a weekend and denied on a holiday**

![INSERT, UPDATE and DELETE denied on a weekday; INSERT allowed on a weekend and denied on a holiday](phase6_01_day_rule.png)

**Audit log with users, ALLOWED and DENIED**

![Audit log with users, ALLOWED and DENIED](phase6_02_audit_log.png)

**SQL injection works on unsafe code and fails on ours**

![SQL injection works on unsafe code and fails on ours](phase6_03_sql_injection.png)

**A user without privileges is blocked**

![A user without privileges is blocked](phase6_04_clerk_blocked.png)

**TKPROF totals of the two traced transactions**

![TKPROF totals of the two traced transactions](phase6_05_tkprof.png)
