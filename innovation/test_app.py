"""Automatic check of the app against the real PDB: no page may crash, and a weekday change must be refused.

Name: Sarah Munyana | ID: 29653 | Group: wed | Project: evcharge
Run:  .venv/bin/python innovation/test_app.py
It sets the test date as sarah_admin, and switches it off again at the end.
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


try:
    for account, pages in {"Employee desk": ["Dashboard", "Charging", "Payments", "Session search", "Stations"],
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

    app = open_app("Employee desk", "Dashboard")
    for year in app.main.selectbox[1].options:                  # 0 is the site, 1 the year
        app.main.selectbox[1].set_value(year if year == "All years" else int(year)).run()
        assert not app.exception and not app.error, year
        print(f"PASS  Dashboard filter {year}: {app.metric[0].value} sessions")
finally:
    set_test_date(None)
