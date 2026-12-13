"""Automatic check of the app against the real PDB: no page may crash, and a weekday change must be refused.

Name: Sarah Munyana | ID: 29653 | Group: wed | Project: evcharge
Run:  .venv/bin/python innovation/test_app.py
It sets the test date as sarah_admin. At the end it deletes its own demo sessions and switches the test date off.
"""
import os
from pathlib import Path

import oracledb
from dotenv import load_dotenv
from streamlit.testing.v1 import AppTest

ROOT = Path(__file__).resolve().parent.parent
load_dotenv(ROOT / ".env")
admin = oracledb.connect(user=os.environ["DB_ADMIN_USER"], password=os.environ["DB_ADMIN_PASSWORD"], dsn=os.environ["DB_DSN"])


def set_test_date(text):
    with admin.cursor() as cur:
        cur.execute("BEGIN prc_set_test_date(TO_DATE(:d, 'YYYY-MM-DD')); END;", d=text)


def open_app(account, page=None):
    app = AppTest.from_file(str(ROOT / "innovation/app.py"), default_timeout=60).run()
    app.sidebar.selectbox[0].set_value(account).run()
    if page:
        app.sidebar.radio[0].set_value(page).run()
    assert not app.exception, (account, page, app.exception)
    return app


def delete_demo_sessions():
    """Remove only the sessions created after this test started."""
    set_test_date("2026-12-19")                                  # a Saturday, so the day rule allows it
    with admin.cursor() as cur:
        cur.execute("""DELETE FROM payment WHERE invoice_id IN
                       (SELECT invoice_id FROM invoice WHERE session_id > :s)""", s=last_session)
        cur.execute("DELETE FROM invoice WHERE session_id > :s", s=last_session)
        cur.execute("DELETE FROM charging_session WHERE session_id > :s", s=last_session)
        cur.execute("DELETE FROM maintenance_ticket WHERE ticket_id > :t", t=last_ticket)
    admin.commit()


with admin.cursor() as cursor:
    last_session, last_ticket = cursor.execute("""SELECT (SELECT MAX(session_id) FROM charging_session),
                                                         (SELECT NVL(MAX(ticket_id), 0) FROM maintenance_ticket) FROM dual""").fetchone()
try:
    for account, pages in {"Employee desk": ["Dashboard", "Charging", "Payments", "Session search", "Stations", "Maintenance"],
                           "Driver self-service": ["Charging", "Payments", "Stations"],
                           "Analyst": ["Dashboard", "Audit log", "Stations"]}.items():
        for page in pages:
            open_app(account, page)
            print(f"PASS  {account} / {page} opens")

    set_test_date("2026-12-16")
    app = open_app("Employee desk", "Charging")
    app.button[0].click().run()
    assert "ORA-20100" in app.error[0].value
    print("PASS  Employee on a Wednesday is refused:", app.error[0].value)

    app = open_app("Employee desk", "Session search")
    app.text_input[0].set_value("web' OR '1'='1").run()
    assert any(m.value.startswith("0 sessions") for m in app.main.markdown)
    print("PASS  SQL injection in the search box finds 0 sessions")

    app = open_app("Driver self-service", "Charging")
    app.button[0].click().run()
    print("PASS  Driver on a Wednesday:", app.success[0].value)
    app.button[1].click().run()
    print("PASS  Driver stops:", app.success[0].value)
    app.sidebar.radio[0].set_value("Payments").run()
    app.button[0].click().run()
    print("PASS  Driver pays 1,000 RWF:", app.success[0].value)

    app = open_app("Driver self-service", "Charging")
    app.button[0].click().run()
    app.text_input[0].set_value("Broken cable")                 # sent together with the button of the form
    app.button[1].click().run()
    print("PASS  Driver reports a fault:", app.success[0].value)
    app = open_app("Employee desk", "Maintenance")
    assert "Broken cable" in app.main.selectbox[0].options[-1]
    app.button[0].click().run()
    assert "ORA-20100" in app.error[0].value
    print("PASS  Repair on a Wednesday is refused")
    set_test_date("2026-12-19")
    app.button[0].click().run()
    print("PASS  Repair on a Saturday:", app.success[0].value)
    with admin.cursor() as cur:
        waiting = cur.execute("SELECT COUNT(*) FROM station WHERE status = 'OUT_OF_SERVICE'").fetchone()[0]
    assert waiting == 0
    print("PASS  The station is available again")

    app = open_app("Employee desk", "Dashboard")
    for year in app.main.selectbox[1].options:                  # 0 is the site, 1 the year
        app.main.selectbox[1].set_value(year if year == "All years" else int(year)).run()
        assert not app.exception and not app.error, year
        print(f"PASS  Dashboard filter {year}: {app.metric[0].value} sessions")
finally:
    try:
        delete_demo_sessions()
    finally:
        set_test_date(None)                                      # always back to the real date
