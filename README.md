# EV Charging Financial and Operations Management System (Rwanda)

| | |
|---|---|
| **Student** | Sarah Munyana, 29653, group wed |
| **PDB** | `wed_29653_sarah_evcharge_db` (Oracle AI Database 26ai Free) |
| **Course** | INSY 8311 – Database Development with PL/SQL, AUCA, 2026–2027 Semester I |
| **Instructor** | Eric Maniraguha |

This is my capstone project for INSY 8311. It is an Oracle database for a company that runs electric car chargers in Rwanda. It
records each charging session, calculates the price in RWF, creates the invoice and keeps track of the payment. There is also a small web app
to use it.

![App](innovation/screenshots/01_dashboard.png)

**Jump to:** [Problem](#problem-and-objectives) · [Data](#data-source) · [The seven phases](#the-seven-phases) ·
[Database design](#database-design) · [PL/SQL and security](#plsql-triggers-and-security) · [How to run](#how-to-run) ·
[Innovation](#innovation) · [Pipeline, challenges, future work](#data-pipeline-challenges-and-future-work) · [References](#references)

## Problem and objectives

A charging company has to know who charged, how much energy they used, what they owe and whether they paid. When this is kept in separate
files, some sessions are never billed and broken stations are noticed late.

The main objective is to keep the whole process, from plugging in to paying, in one database. More specifically, the system should:

1. store sessions, stations, drivers, prices, invoices and payments without duplicates (3NF);
2. accept a session only if the driver is active and the station is free;
3. calculate the price in RWF according to the date and time;
4. record all payment attempts and the remaining balance;
5. block changes by employees on weekdays and public holidays, and log every attempt;
6. give staff, drivers and analysts a simple app that follows the same rules.

## Data source

I used a public dataset from Harvard Dataverse, *Replication Data for: A Field Experiment on Workplace Norms and Electric Vehicle Charging
Etiquette* (https://doi.org/10.7910/DVN/NFPQLW). It has 3,395 charging sessions in 24 columns (455 KB, licence CC0 1.0). More details
are in the [dataset card](data/dataset_card.md).

The data comes from workplaces in the US. I could not find a public dataset of charging sessions in Rwanda, so I kept the original data
and did not rename any site. The RWF prices, the public holidays and the time zone are for Rwanda. The prices (250 and 300 RWF per
kWh) are my own assumptions. The file has no invoices or payments. The PL/SQL code creates them from the 379 paid sessions.

## The seven phases

| Phase | What it adds | Status |
|---|---|---|
| 0 | The [project proposal](docs/proposal/proposal.pdf): problem, users, data, rules and innovation | Complete |
| [I](#phase-i--business-process-modeling) | How charging, billing and payment work | Complete |
| [II](#phase-ii--data-sourcing-and-normalization) | One wide file becomes a 3NF design | Complete |
| [III](#phase-iii--database-creation) | The Oracle PDB, its user and its tablespaces | Complete |
| [IV](#phase-iv--tables-and-data-loading) | Tables, rules and the loaded data | Complete |
| [V](#phase-v--plsql-development) | Starting, ending, billing and paying a session | Complete |
| [VI](#phase-vi--triggers-auditing-and-security) | Who may change what, and when | Complete |
| [VII](#phase-vii--innovation-and-presentation) | The web app, the pipeline and the presentation | Complete |

All screenshots are on [this page](screenshots/README.md). The output of each script is in [screenshots/output/](screenshots/output/).

### Phase I – Business Process Modeling

The process I modelled is charging session → billing → payment. The driver scans a station and the system checks both of them before
opening the session. At the end it calculates the cost and creates an invoice, except for free sessions. The driver pays by mobile
money, card or cash, and the finance officer follows up late invoices.

| Deliverable | Where |
|---|---|
| Modeling tool | draw.io (diagrams.net) |
| Published diagram | [Open the diagram](https://viewer.diagrams.net/?nav=1&title=business_process_diagram#Uhttps%3A%2F%2Fraw.githubusercontent.com%2Fmunyana250%2Fsarah_29653_evcharge%2Fmain%2Fdocs%2Fbusiness_process%2Fbusiness_process_diagram.drawio), no account needed |
| Diagram files | [PDF](docs/business_process/business_process_diagram.pdf), [draw.io source](docs/business_process/business_process_diagram.drawio) |
| Supporting explanation, one page | [business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf) |

![Business process diagram](docs/business_process/business_process_diagram.png)

C, R and U on the tasks mean create, retrieve and update. This process never deletes data.

### Phase II – Data Sourcing and Normalization

The original file is one table with 24 columns. Eleven of them can be calculated from the start and end times, so I dropped those. The rest
became 7 tables in 3NF. `DRIVER_SITE` is a junction table, because the distance to work depends on both the driver and the site.

| Deliverable | Where |
|---|---|
| Raw file, exactly as downloaded | [station_data_dataverse.csv](data/raw/station_data_dataverse.csv) |
| Dataset card, with the quality problems counted | [dataset_card.md](data/dataset_card.md) |
| UNF → 1NF → 2NF → 3NF with real rows, and where each field went | [normalization.md](docs/design/normalization.md) |
| ERD and data dictionary | [erd.png](docs/design/erd.png), [draw.io source](docs/design/erd.drawio), [data_dictionary.md](docs/design/data_dictionary.md) |
| One record followed from the file to the tables | [trace_one_record.md](docs/design/trace_one_record.md) |

### Phase III – Database Creation

The PDB has its own admin user, `sarah_admin`, and three tablespaces for data, indexes and temporary work. EM Express is not available in
this Oracle version, and SQL Developer for VS Code has no tablespaces page. I used [a query](queries/07_tablespaces_page.sql) to show the
same information.

| Deliverable | Where |
|---|---|
| PDB, user and tablespaces | [01_create_pdb.sql](database/setup/01_create_pdb.sql), [02_create_user.sql](database/setup/02_create_user.sql), [03_tablespaces.sql](database/setup/03_tablespaces.sql) |
| Archive log mode, and why it belongs to the whole CDB | [04_archive_log.sql](database/setup/04_archive_log.sql) |
| Verification | [05_verify.sql](database/setup/05_verify.sql), [screenshot](screenshots/phase3_01_verify_pdb.png) |

![Tablespaces of the PDB](screenshots/phase3_02_tablespaces.png)

### Phase IV – Tables and Data Loading

The CSV is loaded into a staging table as text, cleaned there, and then moved to the real tables. All 3,395 sessions were loaded, with 85
drivers, 105 stations and 25 sites. There are no orphan rows.

| Deliverable | Where |
|---|---|
| Tables, constraints, indexes and 6 views | [database/ddl/](database/ddl/) |
| Staging, cleaning and loading | [database/dml/](database/dml/) |
| Constraint tests, CASCADE / SET NULL / NO ACTION, validation | [database/tests/](database/tests/) |
| Joins, GROUP BY, subqueries, views, execution plan | [queries/](queries/) |
| Data types, the reason for each table, foreign-key decisions | [data_dictionary.md](docs/design/data_dictionary.md) |

![Tables and sample data](screenshots/phase4_01_tables_and_data.png)

More screenshots: [constraints refusing bad data](screenshots/phase4_02_constraint_tests.png) ·
[delete rules](screenshots/phase4_03_delete_rules.png) · [validation](screenshots/phase4_04_validation.png) ·
[queries and views](screenshots/phase4_05_queries_and_views.png) · [plan before and after the index](screenshots/phase4_06_explain_plan.png)

### Phase V – PL/SQL Development

The [section on PL/SQL](#plsql-triggers-and-security) below explains the main procedures.

| Deliverable | Where |
|---|---|
| Answers to the 8 design questions | [plsql/README.md](plsql/README.md) |
| 4 procedures | [plsql/procedures/](plsql/procedures/) |
| 6 functions | [plsql/functions/](plsql/functions/) |
| 2 packages: `pkg_charging` and `pkg_errors` | [plsql/packages/](plsql/packages/) |
| 5 window-function analyses | [plsql/analytics/](plsql/analytics/README.md) |
| 120 tests, all passing: normal, edge and invalid cases for every subprogram | [tests/](tests/README.md), [results](screenshots/phase5_02_test_results.png) |

Some results from the analyses:
- 14 of the 85 drivers use 51% of the energy.
- Site 493904 has the most sessions but is only 8th in income, because most of its sessions are free.
- At station 474204 the next driver often arrives less than 30 minutes after the last one, so people may be waiting there.

In the test below, the last step of ending a session fails on purpose. Nothing is changed in the database:

![Rollback test](screenshots/phase5_03_rollback_test.png)

More screenshots: [compiled code](screenshots/phase5_01_compiled_objects.png) · [all 120 tests](screenshots/phase5_02_test_results.png) ·
[sites ranked by income](screenshots/phase5_04_window_function.png)

### Phase VI – Triggers, Auditing and Security

Employees cannot insert, update or delete from Monday to Friday or on public holidays. Every attempt is saved in the audit log, even
when it is refused.

| Deliverable | Where |
|---|---|
| Holidays, audit log, rule functions, 12 simple triggers and 1 compound trigger | [plsql/triggers/](plsql/triggers/) |
| Roles and users | [08_roles_and_users.sql](plsql/triggers/08_roles_and_users.sql) |
| Audit log queries | [04_audit_log_queries.sql](queries/04_audit_log_queries.sql) |
| SQL Trace and TKPROF for two transactions | [trace/](trace/) |
| Report | [phase6_report.pdf](docs/phase6_report.pdf) |

![Changes refused on weekdays and holidays](screenshots/phase6_01_day_rule.png)

The full answers are in the [report](docs/phase6_report.pdf). In short:

| Question | Short answer |
|---|---|
| 1. Upcoming month | The function takes the first and last day of the next month. In December, that is January of the next year |
| 2. Compound trigger | On `PAYMENT` I need a check before the statement, one per row and one at the end. A row trigger alone gives ORA-04091 |
| 3. Denied attempts | The log uses an autonomous transaction, so its row stays when the change is cancelled |
| 4. TKPROF | One session took 121 executions. Bulk billing took about 4.3 per session |
| 5. Access | Staff use the package, stations use three procedures and analysts can only read |
| 6. SQL injection | It could happen in the session search. I used bind variables and a fixed list of sort columns |
| 7. Testing dates | The administrator can set a test date, so I did not have to wait for a weekend |
| 8. Feedback | The audit log worked well. Connecting to Oracle in Docker was the hardest part |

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

There are 15 tables and 12 foreign keys. The main one is `CHARGING_SESSION`, which links the driver and the station to the invoice. The grey tables have
no foreign keys. Every column is explained in the [data dictionary](docs/design/data_dictionary.md).

![ERD](docs/design/erd.png)

## PL/SQL, triggers and security

| Step | Code | What it does |
|---|---|---|
| Plug in | `prc_start_session` | Checks the driver and the station, then opens the session |
| Unplug | `prc_end_session` | Saves the energy, frees the station and asks for the invoice. A fault opens a maintenance ticket |
| Bill | `prc_generate_invoice` | Uses `fn_active_tariff` and `fn_session_cost`. A free session gets no invoice |
| Pay | `prc_record_payment` | Takes the amount and gives back the balance that is left |

Employees use these through the package `pkg_charging`, which also has bulk billing, overdue invoices, reconciliation and maintenance
tickets. The procedures do not commit. The program that calls them does.

For security:
- triggers on 13 tables apply the weekday and holiday rule, and the one on `PAYMENT` also prevents overpayment;
- allowed and denied attempts are saved in `AUDIT_LOG`;
- staff, stations and analysts have separate accounts, and none of them can change a table directly;
- the station account can work every day, because drivers also charge on weekdays;
- user input goes in as bind variables. An injection that returned all 3,395 sessions in an unsafe test function returned 0 in mine.

## How to run

You need Docker with the Oracle Database Free container named `oracle-free` (port 1521), SQLcl (`sqlcl`), and Python 3.11 or newer.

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

After step 6, changes are refused on weekdays, also for `sarah_admin`. To test on a weekday, set a Saturday with
`EXEC prc_set_test_date(DATE '2026-12-19')` and switch it off afterwards with `EXEC prc_set_test_date(NULL)`.

For a quick check of phases III to VI, run [00_verify_everything.sql](queries/00_verify_everything.sql) in SQL Developer.

### If it does not connect

1. `docker ps` must show `oracle-free` as healthy. If not, run `docker start oracle-free` and wait a moment.
2. Use host `localhost`, port `1521` and service name `wed_29653_sarah_evcharge_db`. ORA-12514 means the service name is wrong or the PDB is closed.
3. The user is `sarah_admin`. ORA-01017 means a wrong username or password.
4. In VS Code, use the Oracle SQL Developer extension, not the SQL Server one.

## Innovation

I built a web app with Python (Streamlit and python-oracledb). Employees can start and stop sessions, record payments and close repaired faults, drivers can do
it themselves, and analysts can see the reports and the audit log.

The app calls the PL/SQL procedures, so the triggers still apply. Here an employee tries to start a session on a Wednesday:

![The app shows the refusal of the trigger](innovation/screenshots/02_employee_denied_weekday.png)

```bash
.venv/bin/streamlit run innovation/app.py --server.address localhost
```

The installation steps and more screenshots are in [innovation/README.md](innovation/README.md).

## Data pipeline, challenges and future work

![Data pipeline](docs/pipeline/data_pipeline.png)

### Challenges

The hardest part was setting up Oracle in Docker and connecting to it. The database was running, but I could not log in. I was using the wrong
username, and VS Code was opening my SQL files with the SQL Server extension. I fixed it by checking the container, the port, the PDB
name and the user one by one.

Other problems:

- All the dates in the file had the wrong century (0014 instead of 2014). I corrected them in the staging table.
- It was not clear what "public holidays of the upcoming month" means, because today is never in next month. I decided that the holidays
  of January are planned in December and blocked when they arrive.
- A payment of 10.5 RWF was saved as 11, because the parameter had the type of a whole-number column. A test showed it and I changed the type.
- Two constraints still had automatic names (`SYS_C...`). I renamed them.

### Future work

- Let drivers reserve a station, because some stations look busy.
- Connect to a real mobile money service. Now the payment result is entered by hand.
- Run the billing and the overdue check every night with `DBMS_SCHEDULER`.
- Use data from a charging company in Rwanda.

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
