# EV Charging Financial and Operations Management System (Rwanda)

| | |
|---|---|
| **Student** | Sarah Munyana, 29653, group wed |
| **PDB** | `wed_29653_sarah_evcharge_db` (Oracle AI Database 26ai Free) |
| **Course** | INSY 8311 – Database Development with PL/SQL, AUCA, 2026–2027 Semester I |
| **Instructor** | Eric Maniraguha |

A driver plugs in a car, charges for two hours and leaves. Someone has to know which station was used, how much energy went
into the car, what it costs in francs, and whether the driver paid. This project is the Oracle database that keeps track of
all that, with a small web app on top.

![App](innovation/screenshots/01_dashboard.png)

**Jump to:** [Problem](#problem-and-objectives) · [Data](#data-source) · [The seven phases](#the-seven-phases) ·
[Database design](#database-design) · [PL/SQL and security](#plsql-triggers-and-security) · [How to run](#how-to-run) ·
[Innovation](#innovation) · [Pipeline, challenges, future work](#data-pipeline-challenges-and-future-work) · [References](#references)

## Problem and objectives

**Problem.** If a charging operator keeps sessions in one place, prices in another and payments in a third, simple questions
become hard. Was this session billed? Who still owes money? Is that station broken, or just busy? The operator loses income
without noticing, and drivers arrive at stations that do not work.

**Main objective.** Follow every charging session in one database, from plug-in to payment.

**Specific objectives**
1. Keep each fact once: sessions, stations, drivers, tariffs, invoices and payments, all in 3NF.
2. Let only active drivers charge, at a station that is free. One car per station.
3. Price each session in RWF, with a tariff that depends on the date and the hour.
4. Record every payment attempt, even a failed one, and always know what is left to pay.
5. Stop employees from changing data on weekdays and public holidays, and write down every attempt.
6. Give staff, drivers and analysts an app that cannot go around these rules.

## Data source

The sessions are real. They come from *Replication Data for: A Field Experiment on Workplace Norms and Electric Vehicle
Charging Etiquette* on Harvard Dataverse: https://doi.org/10.7910/DVN/NFPQLW. The file has 3,395 sessions and 24 columns
(455 KB), and its licence is CC0 1.0. The [dataset card](data/dataset_card.md) lists its problems, with counts.

**It is American data, not Rwandan.** We found no public dataset of charging sessions in Rwanda, so the project does not
pretend to have one: no site was renamed after a place in Kigali. What is Rwandan is the system around the data: prices in RWF, the
public holidays and Kigali time. The two tariffs (250 and 300 RWF per kWh) are our own assumptions. Invoices and payments
were not in the file. Our PL/SQL creates them from the 379 sessions that were paid.

## The seven phases

| Phase | What it adds | Status |
|---|---|---|
| [I](#phase-i--business-process-modeling) | How charging, billing and payment work | Complete |
| [II](#phase-ii--data-sourcing-and-normalization) | One wide file becomes a 3NF design | Complete |
| [III](#phase-iii--database-creation) | The Oracle PDB, its user and its tablespaces | Complete |
| [IV](#phase-iv--tables-and-data-loading) | Tables, rules and the loaded data | Complete |
| [V](#phase-v--plsql-development) | Starting, ending, billing and paying a session | Complete |
| [VI](#phase-vi--triggers-auditing-and-security) | Who may change what, and when | Complete |
| [VII](#phase-vii--innovation-and-presentation) | The web app, the pipeline and the presentation | Complete |

Every screenshot is on [one page](screenshots/README.md), and the text output of every script is in [screenshots/output/](screenshots/output/).

### Phase I – Business Process Modeling

**The process: charging session → billing → payment.** A driver scans a station. If both are valid, the session opens and the
station is marked as in use. When the driver stops, the system works out the cost and creates an invoice, unless the session is
free. The driver pays by mobile money, card or cash, and the finance officer follows up what is still unpaid.

| Deliverable | Where |
|---|---|
| Modeling tool | draw.io (diagrams.net) |
| Published diagram | [Open the diagram](https://viewer.diagrams.net/?nav=1&title=business_process_diagram#Uhttps%3A%2F%2Fraw.githubusercontent.com%2Fmunyana250%2Fsarah_29653_evcharge%2Fmain%2Fdocs%2Fbusiness_process%2Fbusiness_process_diagram.drawio), no account needed |
| Diagram files | [PDF](docs/business_process/business_process_diagram.pdf), [draw.io source](docs/business_process/business_process_diagram.drawio) |
| Supporting explanation, one page | [business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf) |

![Business process diagram](docs/business_process/business_process_diagram.png)

The letters on the tasks show what happens to the data: **C**reate, **R**etrieve, **U**pdate. Nothing is deleted.

### Phase II – Data Sourcing and Normalization

The raw file is one wide table, and some columns only repeat what others say: eleven of them can be calculated from the start
and end times. After normalization, 24 columns became 7 related tables.

The least obvious table is `DRIVER_SITE`. The distance from home to work looks like a fact about the driver, but the same driver
can charge at two sites. So the distance belongs to the pair, and the pair needs its own table.

| Deliverable | Where |
|---|---|
| Raw file, exactly as downloaded | [station_data_dataverse.csv](data/raw/station_data_dataverse.csv) |
| Dataset card, with the quality problems counted | [dataset_card.md](data/dataset_card.md) |
| UNF → 1NF → 2NF → 3NF with real rows, and where each field went | [normalization.md](docs/design/normalization.md) |
| ERD and data dictionary | [erd.png](docs/design/erd.png), [draw.io source](docs/design/erd.drawio), [data_dictionary.md](docs/design/data_dictionary.md) |
| One record followed from the file to the tables | [trace_one_record.md](docs/design/trace_one_record.md) |

### Phase III – Database Creation

The project has its own PDB, its own admin user (`sarah_admin`) and three tablespaces: one for data, one for indexes and one
for temporary work.

EM Express no longer exists in this Oracle version. The brief allows SQL Developer's DBA panel instead, but the DBA panel in SQL Developer for VS
Code has no tablespaces page. [This query](queries/07_tablespaces_page.sql) shows the same information: PDB, user and tablespaces.

| Deliverable | Where |
|---|---|
| PDB, user and tablespaces | [01_create_pdb.sql](database/setup/01_create_pdb.sql), [02_create_user.sql](database/setup/02_create_user.sql), [03_tablespaces.sql](database/setup/03_tablespaces.sql) |
| Archive log mode, and why it belongs to the whole CDB | [04_archive_log.sql](database/setup/04_archive_log.sql) |
| Verification | [05_verify.sql](database/setup/05_verify.sql), [screenshot](screenshots/phase3_01_verify_pdb.png) |

![Tablespaces of the PDB](screenshots/phase3_02_tablespaces.png)

### Phase IV – Tables and Data Loading

The CSV first goes into a staging table where everything is text. It is cleaned there, and only then moved into the real tables. The strangest
problem was the dates: every session was in the year 0014 or 0015 instead of 2014 or 2015.

All 3,395 sessions arrived, with 85 drivers, 105 stations and 25 sites, and no orphan rows.

| Deliverable | Where |
|---|---|
| Tables, constraints, indexes and 5 views | [database/ddl/](database/ddl/) |
| Staging, cleaning and loading | [database/dml/](database/dml/) |
| Constraint tests, CASCADE / SET NULL / NO ACTION, validation | [database/tests/](database/tests/) |
| Joins, GROUP BY, subqueries, views, execution plan | [queries/](queries/) |
| Data types, the reason for each table, foreign-key decisions | [data_dictionary.md](docs/design/data_dictionary.md) |

![Tables and sample data](screenshots/phase4_01_tables_and_data.png)

More screenshots: [constraints refusing bad data](screenshots/phase4_02_constraint_tests.png) ·
[delete rules](screenshots/phase4_03_delete_rules.png) · [validation](screenshots/phase4_04_validation.png) ·
[queries and views](screenshots/phase4_05_queries_and_views.png) · [plan before and after the index](screenshots/phase4_06_explain_plan.png)

### Phase V – PL/SQL Development

The rules of the business live here, not in the app. A summary is in [PL/SQL, triggers and security](#plsql-triggers-and-security).

| Deliverable | Where |
|---|---|
| Answers to the 8 design questions | [plsql/README.md](plsql/README.md) |
| 4 procedures | [plsql/procedures/](plsql/procedures/) |
| 6 functions | [plsql/functions/](plsql/functions/) |
| 2 packages: `pkg_charging` and `pkg_errors` | [plsql/packages/](plsql/packages/) |
| 5 window-function analyses | [plsql/analytics/](plsql/analytics/README.md) |
| 120 tests, all passing: normal, edge and invalid cases for every subprogram | [tests/](tests/README.md), [results](screenshots/phase5_02_test_results.png) |

Some answers the analyses gave:
- **14 of the 85 drivers use 51% of all the energy.** Losing a few of them would hurt.
- **Site 493904 is the busiest but only 8th in income,** because most of its sessions are free.
- **At station 474204, the next driver often plugs in within 30 minutes** of the last one leaving. That suggests people are
  waiting, so it is the first place to add a station.

This screenshot shows what happens when ending a session fails half-way. The state before and after is the same:

![Rollback test](screenshots/phase5_03_rollback_test.png)

More screenshots: [compiled code](screenshots/phase5_01_compiled_objects.png) · [all 120 tests](screenshots/phase5_02_test_results.png) ·
[sites ranked by income](screenshots/phase5_04_window_function.png)

### Phase VI – Triggers, Auditing and Security

Employees cannot insert, update or delete from Monday to Friday, or on a public holiday. A refused change disappears, but the
attempt stays in the audit log with the user, the time, the table and the reason.

| Deliverable | Where |
|---|---|
| Holidays, audit log, rule functions, 12 simple triggers and 1 compound trigger | [plsql/triggers/](plsql/triggers/) |
| Roles and users | [08_roles_and_users.sql](plsql/triggers/08_roles_and_users.sql) |
| Audit log queries | [04_audit_log_queries.sql](queries/04_audit_log_queries.sql) |
| SQL Trace and TKPROF for two transactions | [trace/](trace/) |
| Report | [phase6_report.pdf](docs/phase6_report.pdf) |

![Changes refused on weekdays and holidays](screenshots/phase6_01_day_rule.png)

**The report questions, in short** (full answers in the [report](docs/phase6_report.pdf))

| Question | Answer |
|---|---|
| 1. Which holidays are in the upcoming month? | From the first to the last day of the next month. In December that is January of the next year |
| 2. Why a compound trigger? | On `PAYMENT` we check the day first, collect the invoices row by row, and check for overpayment at the end. A simple row trigger would fail with ORA-04091 (mutating table) |
| 3. How does a denied attempt stay in the log? | The log is written in its own transaction, so cancelling the change does not cancel the log |
| 4. What did TKPROF show? | One session needs 121 executions. In bulk billing it is about 4.3 per session |
| 5. Who can do what? | Staff use the package, stations use three procedures, analysts only read. Nobody except the administrator can touch a business table |
| 6. Where could SQL injection happen? | Only in the search, where the user picks the sort column. Values are bind variables, and the column must be on our list |
| 7. How do you test a weekend on a Tuesday? | With a test date that only the administrator can set |
| 8. What worked and what was hard? | The audit log worked well. The connection to Oracle in Docker was the hardest part, then the meaning of "upcoming month" |


More screenshots: [audit log](screenshots/phase6_02_audit_log.png) · [SQL injection](screenshots/phase6_03_sql_injection.png) ·
[blocked user](screenshots/phase6_04_clerk_blocked.png) · [TKPROF](screenshots/phase6_05_tkprof.png)

### Phase VII – Innovation and Presentation

| Deliverable | Where |
|---|---|
| Web app connected to the PDB | [innovation/](innovation/README.md) |
| Data pipeline diagram | [data_pipeline.png](docs/pipeline/data_pipeline.png), [draw.io source](docs/pipeline/data_pipeline.drawio) |
| Presentation, 10 slides | [docs/presentation/](docs/presentation/) |
| Live demo, step by step | [demo_script.md](docs/demo_script.md) |

## Database design

`CHARGING_SESSION` is in the middle: almost everything else explains it (who, where, with which app) or follows from it
(invoice, payment). Grey tables have no foreign keys. There are 15 tables and 12 foreign keys. The meaning and reason of every column are in the
[data dictionary](docs/design/data_dictionary.md).

![ERD](docs/design/erd.png)

## PL/SQL, triggers and security

**What happens to one session**

| Step | Code | What it does |
|---|---|---|
| Plug in | `prc_start_session` | Checks the driver and the station, then opens the session |
| Unplug | `prc_end_session` | Saves the energy, frees the station and asks for the invoice. A fault opens a maintenance ticket |
| Bill | `prc_generate_invoice` | Uses `fn_active_tariff` and `fn_session_cost`. A free session gets no invoice |
| Pay | `prc_record_payment` | Takes the amount and gives back the balance that is left |

`pkg_charging` is what the staff use. It calls the same procedures and adds the office work: bulk billing, overdue invoices, reconciliation
and maintenance tickets. None of these procedures commits, because only the caller knows when the whole job is finished.

**How the data is protected**
- **Day rule:** triggers on 13 tables refuse changes by employees on weekdays and holidays. All 39 combinations (13 tables, three operations) are tested. On `PAYMENT` a compound trigger also stops an invoice from being overpaid.
- **Audit log:** it is written in a separate (autonomous) transaction, so a DENIED row survives the rollback.
- **Roles:** staff, stations and analysts have separate accounts, and none of them can touch a business table directly. The station account
  is free from the day rule, because drivers also need to charge on a Monday.
- **SQL injection:** values are bind variables, and the sort column must be on a fixed list. The same attack that returned all 3,395 sessions from an
  unsafe test function returns 0 from ours.

To test the rule without waiting for a Monday, `prc_set_test_date` gives the database a pretend date. Only the admin can use it, and each use is logged.

## How to run

**You need:** Docker with the Oracle Database Free container named `oracle-free` (port 1521), SQLcl (`sqlcl`), and Python 3.11 or newer.

```bash
docker start oracle-free
cp .env.example .env          # then fill in the passwords

# Once only: the PDB, its user and its tablespaces (as SYSDBA, inside the container)
scripts/run_sys.sh database/setup/01_create_pdb.sql <your_password>
scripts/run_sys.sh database/setup/02_create_user.sql
scripts/run_sys.sh database/setup/03_tablespaces.sql
scripts/run_sys.sh database/setup/04_archive_log.sql
scripts/run_sql.sh database/setup/05_verify.sql

# Everything else, in the right order (deletes and reloads the project tables)
scripts/run_all.sh

# Check that everything works. Safe at any time: it does not reload the data
scripts/verify.sh

# Optional: SQL Trace and TKPROF
trace/run_tkprof.sh
```

`run_all.sh` runs the scripts below. To run one by hand, use `scripts/run_sql.sh <file>`, or open it in SQL Developer.

| Order | Scripts | What they do |
|---|---|---|
| 1 | `database/ddl/01` to `04` | Tables, constraints, indexes, views |
| 2 | `database/dml/05` to `07` | Load the CSV into staging, clean it, fill the tables |
| 3 | `database/tests/08` to `10` | Constraint tests, delete rules, validation |
| 4 | `plsql/packages/01`, `functions/02` to `07`, `procedures/08` to `11`, `packages/12` | Business logic |
| 5 | `database/dml/11_run_billing.sql` | Invoices and payments for the dataset |
| 6 | `plsql/triggers/01` to `08` | Holidays, audit log, rule, triggers, secure search, users |
| 7 | `queries/01` to `03`, `plsql/analytics/01` to `05` | Queries, execution plan, window functions |
| 8 | `tests/00` to `05`, `11`, `07`, `09`, `08` (as clerk), `10` (as channel), `06` | All tests; `06` shows the results |
| 9 | `queries/04_audit_log_queries.sql` | Audit log |
| Any time | `queries/00`, `05`, `06`, `07` | One-click check, tables and sample rows, compile check, tablespaces. They only read, and `05` to `07` are not part of `run_all.sh` |

**If a change is refused, look at the calendar first.** After step 6, the day rule also applies to `sarah_admin`. Set a weekend date with
`EXEC prc_set_test_date(DATE '2026-12-19')`, and turn it off with `EXEC prc_set_test_date(NULL)` when you finish.

In a hurry? Run [00_verify_everything.sql](queries/00_verify_everything.sql) in SQL Developer. It checks phases III to VI in one go.

### If it does not connect

Check in this order, and stop at the first problem:

| Check | How | If it is wrong |
|---|---|---|
| 1. Is the container running? | `docker ps` shows `oracle-free` as *healthy* | `docker start oracle-free`, then wait until it is healthy |
| 2. Is it the right port? | Host `localhost`, port `1521` | Use an Oracle tool. A web browser cannot open this port |
| 3. Is it the right database? | Service name `wed_29653_sarah_evcharge_db`, not `FREE` | ORA-12514 means the name is wrong or the PDB is closed |
| 4. Is it the right user? | `sarah_admin`, not `Sarah` | ORA-01017 means a wrong username or password |
| 5. Is it the right extension? | Oracle SQL Developer in VS Code, not SQL Server | Choose the connection again at the bottom right |

The data is in the Docker volume `oracle-data`, so restarting the container does not delete it.

## Innovation

The app is written in Python with Streamlit and python-oracledb. Employees start and stop sessions and take payments, drivers serve themselves, and analysts
read the reports and the audit log. Each group connects with its own database account.

The app decides nothing about the rules. It calls the PL/SQL procedures, so if an employee tries to start a session on a Wednesday, the trigger
says no and the app shows Oracle's message:

![The app shows the refusal of the trigger](innovation/screenshots/02_employee_denied_weekday.png)

```bash
.venv/bin/streamlit run innovation/app.py --server.address localhost
```

Installation, versions and more screenshots: [innovation/README.md](innovation/README.md).

## Data pipeline, challenges and future work

![Data pipeline](docs/pipeline/data_pipeline.png)

### Challenges
**The hardest part came before any SQL: getting Oracle to run in Docker and connecting to it.** The container was running and the database
was healthy, but the connection was still refused. From the outside, every cause looks the same: "it does not connect". There were in fact
two small problems. The username was typed as `Sarah` instead of `sarah_admin`, which gives ORA-01017. And VS Code had two database extensions, so the SQL files opened in the one for Microsoft SQL Server, which
cannot talk to Oracle.

What helped was to stop guessing and check one layer at a time: the container, the port, the PDB, the username, the password. That order is
now in [If it does not connect](#if-it-does-not-connect).

**Every date was two thousand years old.** The file says 0014 and 0015 instead of 2014 and 2015, on all 3,395 rows. Nothing
fails when you load that, because Oracle accepts the year 14. It only showed up when the quality problems were counted. The century is now
corrected in the staging table, and the raw file stays as it was.

**Where does the distance belong?** At first it looks like a fact about the driver. But 34 drivers charge at more than one site, and the
distance is different each time. It needed its own table, `DRIVER_SITE`.

**The holiday rule can be read in two ways.** "Public holidays of the upcoming month" cannot mean *next month, seen from today*,
because today is never in next month and nothing would ever be refused. We read it as a plan: in December you prepare the holidays of January, and the
block works when those days arrive.

**You cannot wait for a Saturday to test a weekend.** The rule takes its date from a function, so the administrator can set a test date.
Each use is logged, otherwise it would be an easy way around the rule.

**Half a franc disappeared.** A payment of 10.5 RWF was accepted as 11. The parameter copied the type of a whole-number column, so Oracle
rounded the amount before our check could see it. A test found this, not a person.

**Names we did not choose.** Two constraints were still called `SYS_C…`, although the others had proper names. They came from
identity columns. They have names now, and the one-click check looks for this mistake.

**The tools were not always what the brief expected.** EM Express is gone from this Oracle version, and SQL Developer for VS Code has no
tablespaces page, so a query shows that information instead.

### Future work
- **Reservations.** Short gaps between drivers at busy stations suggest that people wait. Booking a station would help them.
- **A real mobile money connection.** Today the payment result is entered by hand. The provider should send it.
- **Night jobs.** Billing and the overdue check could run by themselves with `DBMS_SCHEDULER`.
- **Rwandan sessions.** With data from a local operator, the analyses would describe drivers here, not in the US.

## References

Asensio, O. I., Apablaza, C. Z., Lawson, M. C., & Walsh, S. E. (2020). *Replication data for: A field experiment on workplace
norms and electric vehicle charging etiquette* (Version 1) [Data set]. Harvard Dataverse. https://doi.org/10.7910/DVN/NFPQLW

Asensio Lab. (n.d.). *Workplace charging experiment* [Source code and data dictionary]. GitHub.
https://github.com/asensio-lab/workplace-charging-experiment

Government of Rwanda. (n.d.). *Holidays*. Retrieved December 12, 2026, from https://www.gov.rw/holidays

Mataf. (n.d.). *US dollar to Rwandan franc rate*. Retrieved December 12, 2026, from https://www.mataf.net/en/currency/converter-USD-RWF

Office Holidays. (n.d.). *Official holidays in Rwanda in 2027*. Retrieved December 12, 2026, from
https://www.officeholidays.com/countries/rwanda/2027

Oracle. (n.d.). *Oracle Database documentation*. https://docs.oracle.com/en/database/oracle/oracle-database/

Pure Africa News. (2025, September 18). *Rwanda: Electricity tariffs updated for the first time since 2020*.
https://www.pureafricanews.com/2025/09/18/rwanda-electricity-tariffs-updated-for-the-first-time-since-2020/
