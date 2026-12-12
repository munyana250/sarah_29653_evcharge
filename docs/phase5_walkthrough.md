# Phase V Walkthrough: PL/SQL

**Built:** `plsql/`, `tests/`, `plsql/analytics/`. Design answers: `plsql/README.md`. **Run:** steps 4, 5, 7 and 8 of the README.

## Likely defence questions
**Function or procedure?** A function returns one value and can be used in SQL. A procedure does a task and can return several values with OUT.

**Show IN OUT.** In `prc_record_payment` the amount goes in, and the balance comes back in the same variable.

**Why `FOR UPDATE`?** It locks the station row. Two drivers who press Start at the same moment cannot both take it: the second one waits, then sees IN_USE.

**Why `EXIT WHEN v_batch.COUNT = 0` and not `%NOTFOUND`?** With LIMIT 100, the last batch has 79 rows and already sets %NOTFOUND. We would lose those 79 rows.

**SAVEPOINT or ROLLBACK?** ROLLBACK undoes the whole transaction. ROLLBACK TO a savepoint undoes only our procedure, and the caller's earlier work stays.

**What does WHEN OTHERS do here?** It never hides an error. Our own messages pass through, and others are raised again with the name of the subprogram.

**What is a predefined and a user-defined exception?** NO_DATA_FOUND is predefined. `e_driver_suspended` is ours. `PRAGMA EXCEPTION_INIT` gives a name to ORA-02291.

**RANK or DENSE_RANK?** After a tie for place 1, RANK gives 3 and DENSE_RANK gives 2.

**What was your worst bug?** See "A mistake the tests found" in `tests/README.md`.
