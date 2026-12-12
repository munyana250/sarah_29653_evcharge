# Phase IV Walkthrough: tables, loading, validation

**Built:** `database/ddl`, `database/dml`, `database/tests`, `queries`, data dictionary, ERD. **Run:** steps 1 to 3 and 7 of the README.

## Likely defence questions
**Why a staging table with only text?** No row is refused during the load. We clean in SQL, and count what we change.

**What did cleaning change?** 3,395 start dates, 3,395 end dates and 1,065 distances. Spaces, spelling and duplicates: 0 rows. The steps still run, so a new file would be cleaned too.

**Why change the century as text?** Adding 2000 years to a date in the year 14 crosses a calendar reform. Text is simpler and safe.

**Why are new ids so high (10,000,000)?** Dataset ids are smaller, so they can never clash, and the number shows where a row comes from.

**How does a function-based unique index enforce a rule?** For CLOSED sessions the expression is NULL, and NULL is not indexed. So only OPEN sessions are compared, and a station can have just one.

**Why is the invoice amount stored, if it can be calculated?** A bill must not change when the tariff changes later.

**Why NO ACTION from INVOICE to CHARGING_SESSION?** Financial history must not disappear.

**READ ONLY or CHECK OPTION?** READ ONLY forbids every change through the view. CHECK OPTION allows changes, if the row still belongs to the view.

**What did the index change?** Cost 9 (full scan) became cost 3 (range scan). On a small table the difference is small; it grows with the data.
