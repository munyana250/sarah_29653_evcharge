# Innovation: EV Charging desk (web app)

**Option:** user interface that calls PL/SQL, with a small dashboard and a view on the audit log.
**Tools:** Streamlit 1.68.0, python-oracledb 26.2.0 (thin mode: no Oracle client to install), Python 3.14.

## What it does

| Who | Database account | Pages |
|---|---|---|
| Employee desk | `evc_clerk` | Dashboard, Charging, Payments, Session search, Stations, Maintenance |
| Driver self-service | `evc_channel` | Charging, Payments, Stations |
| Analyst | `evc_analyst` | Dashboard, Audit log, Stations |

## How to connect and run

```bash
docker start oracle-free
python3 -m venv .venv
.venv/bin/pip install -r innovation/requirements.txt
cp .env.example .env        # fill in: DB_DSN=localhost:1521/wed_29653_sarah_evcharge_db and <your_password> for each user
.venv/bin/streamlit run innovation/app.py --server.address localhost
```
Run it from the project folder, because the colours are in `.streamlit/config.toml`. Open http://localhost:8501. Automatic check: `.venv/bin/python innovation/test_app.py`. It really uses the app, and
deletes its demo sessions at the end. The audit log keeps the attempts.

## Why it cannot go around the rules
- **It never writes to a table.** It calls `pkg_charging` or the procedures, so every trigger fires.
- **The accounts have no table privileges.** Even changed app code could not insert a row directly.
- **Everything typed by the user is a bind variable.** The injection text in the search page finds 0 sessions.
- **Passwords are only in `.env`,** which is not in Git.

## Live demo
1. As sarah_admin: `EXEC prc_set_test_date(DATE '2026-12-16')` (a Wednesday).
2. **Employee desk → Charging → Start charging:** refused, with the message of the trigger.
3. **Driver self-service → Charging:** the same action works, because drivers may charge every day. Stop it, then pay in **Payments**.
4. **Analyst → Audit log:** the refused attempt of EVC_CLERK is at the top.
5. **Employee desk → Session search:** type `web' OR '1'='1`. Result: 0 sessions.
6. Optional: report a fault when stopping a session. The station goes out of service. Set a Saturday (`DATE '2026-12-19'`) and close the fault
   in **Employee desk → Maintenance**. The station is available again.
7. `EXEC prc_set_test_date(NULL)`.

## Screenshots
All taken from the running app on the real PDB.

![Dashboard](screenshots/01_dashboard.png)
![Employee refused](screenshots/02_employee_denied_weekday.png)
![Injection fails](screenshots/03_injection_fails.png)
![Audit log](screenshots/04_audit_log.png)
![Payments](screenshots/05_payments.png)
![Stations](screenshots/06_stations.png)
