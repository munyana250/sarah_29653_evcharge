# Project Proposal: EV Charging Financial and Operations Management System (Rwanda)

**Sarah Munyana · 29653 · Group wed** · INSY 8311, Database Development with PL/SQL · Instructor: Eric Maniraguha · 13 December 2026

## 1. Problem

More electric cars and motorcycles are used in Rwanda, so companies that run charging stations have more sessions to manage. If sessions, prices and payments are kept in separate files, some sessions are never billed, unpaid invoices are hard to find, and a broken station is noticed late. This affects the company, which loses income, and the drivers, who arrive at stations that do not work.

## 2. Objectives

**Main objective:** to build an Oracle database that follows each charging session from the start of charging to the payment.

**Specific objectives:**

- store drivers, sites, stations, sessions, tariffs, invoices and payments in Third Normal Form;
- calculate the cost of each session in RWF and create the invoice with PL/SQL;
- record payments and always show the balance that is left;
- control who can change data and when, and keep a log of every attempt;
- give reports on income, energy and busy stations through a simple web app.

## 3. Users

| User | What they can do |
|---|---|
| Driver (at the station) | Start and stop a session, report a fault, pay an invoice |
| Employee | Do the same for a driver, search sessions, follow unpaid invoices, close repaired faults |
| Analyst | Read the reports and the audit log, without changing anything |
| Administrator | Manage the database, the tariffs, the holidays and the user accounts |

## 4. Data

The data is *Replication Data for: A Field Experiment on Workplace Norms and Electric Vehicle Charging Etiquette* from Harvard Dataverse (https://doi.org/10.7910/DVN/NFPQLW, licence CC0 1.0). It is a CSV file with 3,395 charging sessions, 85 drivers, 105 stations and 25 sites.

The sessions were recorded at workplaces in the US, because I did not find a public dataset of charging sessions in Rwanda. The prices in RWF, the public holidays and the time zone are for Rwanda. The prices are my own assumptions.

## 5. Business rules

1. Only an active driver can start a session, and a driver can have only one open session.
2. A session can start only at an available station.
3. The energy of one session must be between 0 and 150 kWh.
4. The price depends on the tariff for that date and hour. The evening, from 17:00 to 23:00, has a higher price.
5. A free session has no invoice. Other invoices must be paid within 14 days.
6. A payment cannot be higher than the balance. A failed payment is recorded but does not reduce the balance.
7. When a fault is reported, the station is out of service until the fault is closed.
8. Employees cannot change data from Monday to Friday or on public holidays. Every attempt is logged.

## 6. Questions the system answers

1. Which sites bring the most income?
2. How does income change from month to month?
3. How much energy has each station delivered over time?
4. At which stations do drivers arrive soon after each other?
5. Which drivers use the most energy?

## 7. Tools and innovation

The database runs on Oracle Database Free in Docker, with its own PDB. The business rules are written in PL/SQL (procedures, functions, a package and triggers).

For the innovation I chose a **user interface**: a web app made with Python and Streamlit. It calls the PL/SQL procedures, so the rules of the database also apply in the app. It also has a small dashboard and shows the audit log.

## 8. Work by phase

| Phase | Work |
|---|---|
| I | Model the process from charging to payment |
| II | Check the data, normalize it to 3NF and draw the ERD |
| III | Create the PDB, the admin user and the tablespaces |
| IV | Create the tables, then clean, load and validate the data |
| V | Write and test the PL/SQL code |
| VI | Add triggers, the audit log, user roles and tracing |
| VII | Build the web app, finish the documentation and present |

## 9. Limits

The project does not connect to a real mobile money service or to real charging machines. The result of a payment and the energy are entered in the app.
