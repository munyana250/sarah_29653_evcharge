"""EV Charging desk: a small web app on top of the project PDB.

Name: Sarah Munyana | ID: 29653 | Group: wed | Project: evcharge
Run:  .venv/bin/streamlit run innovation/app.py

Rules of this app
 - It never writes to a table. Every change calls a PL/SQL procedure, so the triggers always decide.
 - Every value typed by a user is sent as a bind variable, so it can never become SQL.
 - Each kind of user has a separate database account with only the privileges it needs.
"""
import os
from pathlib import Path

import oracledb
import pandas as pd
import streamlit as st
from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parent.parent / ".env")
OWNER = "sarah_admin"          # the schema that owns the objects (a constant, never user input)
BLUE = "#2a78d6"

ACCOUNTS = {
    "Employee desk": ("CLERK", "Staff. The weekday and holiday rule applies."),
    "Driver self-service": ("CHANNEL", "Automatic station account. Drivers can charge every day."),
    "Analyst": ("ANALYST", "Read only: reports and the audit log."),
}

st.set_page_config(page_title="EV Charging Rwanda", page_icon="⚡", layout="wide")


# ---------- database helpers ----------
def connect(prefix):
    """One connection per account and browser session."""
    key = f"connection_{prefix}"
    if key not in st.session_state:
        st.session_state[key] = oracledb.connect(     # thin mode: no Oracle client needed
            user=os.environ[f"{prefix}_USER"],
            password=os.environ[f"{prefix}_PASSWORD"],
            dsn=os.environ["DB_DSN"],
        )
    return st.session_state[key]


def query(sql, **binds):
    with conn.cursor() as cur:
        cur.execute(sql, binds)
        return pd.DataFrame(cur.fetchall(), columns=[c[0].lower() for c in cur.description])


def call(procedure, args):
    """Call a PL/SQL procedure. The app is the caller, so COMMIT and ROLLBACK are here."""
    with conn.cursor() as cur:
        values = [cur.var(a) if a is oracledb.NUMBER else a for a in args]
        try:
            result = cur.callproc(f"{OWNER}.{procedure}", values)
            conn.commit()
            return result
        except oracledb.DatabaseError as error:
            conn.rollback()
            st.error(error.args[0].message.split("\n")[0])   # the clear message written in PL/SQL
            return None


# ---------- sidebar ----------
st.sidebar.title("⚡ EV Charging")
account = st.sidebar.radio("Who is using the app?", list(ACCOUNTS))
prefix, note = ACCOUNTS[account]
st.sidebar.caption(note)
try:
    conn = connect(prefix)
except (oracledb.Error, KeyError) as error:
    st.error(f"Cannot connect to the database: {error}. Is the container running, and is .env filled in?")
    st.stop()

who = query("SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS db_user FROM dual").iloc[0]
st.sidebar.markdown(f"**PDB:** {who.pdb}  \n**Database user:** {who.db_user}")


def show_day_rule():
    row = query(f"SELECT {OWNER}.fn_business_date AS d, {OWNER}.fn_check_day AS decision FROM dual").iloc[0]
    day = f"{row.d:%A %d %B %Y}"
    if row.decision == "ALLOWED":
        st.success(f"{day}: changes are allowed.", icon="✅")
    else:
        st.warning(f"{day} is a {row.decision.lower()}: the database will refuse changes by employees.", icon="🔒")


# ---------- pages ----------
def page_dashboard():
    st.header("Dashboard")
    total = query(f"""SELECT COUNT(*) AS sessions, ROUND(SUM(energy_kwh)) AS kwh, NVL(SUM(amount_rwf),0) AS billed,
                             COUNT(DISTINCT driver_id) AS drivers FROM {OWNER}.vw_session_details""").iloc[0]
    owed = query(f"SELECT NVL(SUM(balance_rwf),0) AS owed FROM {OWNER}.vw_invoice_balance").iloc[0].owed
    for column, (label, value) in zip(st.columns(5), [
        ("Sessions", f"{total.sessions:,}"), ("Drivers", f"{total.drivers:,}"), ("Energy (kWh)", f"{total.kwh:,}"),
        ("Billed (RWF)", f"{total.billed:,}"), ("Still owed (RWF)", f"{owed:,}"),
    ]):
        column.metric(label, value)

    sites = query(f"SELECT DISTINCT site_id FROM {OWNER}.vw_monthly_site_summary ORDER BY site_id").site_id
    choice = st.selectbox("Site", ["All sites", *sites])
    site = None if choice == "All sites" else int(choice)
    monthly = query(f"""SELECT TO_CHAR(month_start,'YYYY-MM') AS month, SUM(sessions) AS sessions, SUM(billed_rwf) AS billed_rwf
                        FROM {OWNER}.vw_monthly_site_summary WHERE :site IS NULL OR site_id = :site
                        GROUP BY TO_CHAR(month_start,'YYYY-MM') ORDER BY month""", site=site)
    left, right = st.columns(2)
    left.subheader("Sessions per month")
    left.bar_chart(monthly, x="month", y="sessions", color=BLUE, x_label="", y_label="Sessions")
    right.subheader("Billed per month (RWF)")
    right.bar_chart(monthly, x="month", y="billed_rwf", color=BLUE, x_label="", y_label="RWF")
    with st.expander("Show the numbers"):
        st.dataframe(monthly, hide_index=True)
    st.caption("The history is from a US workplace dataset (2014 to 2015), converted to RWF at one fixed rate. New sessions use our RWF tariff. Months without sessions are not shown.")


def page_charge():
    st.header("Charge a vehicle")
    package = "pkg_charging." if prefix == "CLERK" else ""     # staff use the package, the channel the single procedures
    if prefix == "CLERK":
        show_day_rule()
    if message := st.session_state.pop("message", None):       # shown once, after the page is refreshed
        st.success(message)
    start, end = st.columns(2)
    with start.form("start"):
        st.subheader("1. Start")
        free = query(f"SELECT station_id FROM {OWNER}.vw_station_status WHERE status = 'AVAILABLE' ORDER BY station_id").station_id
        driver = st.number_input("Driver number", value=30828105, step=1)
        station = st.selectbox("Available station", free)
        if st.form_submit_button("Start charging", type="primary"):
            if result := call(f"{package}prc_start_session", [int(driver), int(station), oracledb.NUMBER]):
                st.session_state["session_id"] = int(result[2])
                st.session_state["message"] = f"Session {int(result[2])} is open at station {station}."
                st.rerun()
    with end.form("end"):
        st.subheader("2. Stop")
        session = st.number_input("Session number", value=st.session_state.get("session_id", 0), step=1)
        energy = st.number_input("Energy delivered (kWh)", value=10.0, step=0.5)
        fault = st.text_input("Fault to report (leave empty if none)")
        if st.form_submit_button("Stop charging", type="primary"):
            if result := call(f"{package}prc_end_session", [int(session), energy, fault or None, oracledb.NUMBER, oracledb.NUMBER]):
                cost, invoice = result[3], result[4]
                if invoice:
                    st.session_state["invoice_id"] = int(invoice)
                st.session_state["message"] = (f"Session closed. Cost: {int(cost):,} RWF, invoice {int(invoice)}." if invoice
                                               else "Session closed. Nothing to pay.")
                st.rerun()


def page_payment():
    st.header("Record a payment")
    package = "pkg_charging." if prefix == "CLERK" else ""
    if prefix == "CLERK":
        show_day_rule()
        st.dataframe(query(f"""SELECT invoice_id, driver_id, amount_rwf, paid_rwf, balance_rwf, due_date, status
                               FROM {OWNER}.vw_invoice_balance WHERE balance_rwf > 0 ORDER BY due_date"""), hide_index=True)
    with st.form("payment"):
        invoice = st.number_input("Invoice number", value=st.session_state.get("invoice_id", 0), step=1)
        amount = st.number_input("Amount (RWF)", value=1000, step=100)
        method = st.selectbox("Method", ["MOMO", "CARD", "CASH"])
        reference = st.text_input("Provider reference (leave empty for cash)")
        approved = st.checkbox("The provider approved the payment", value=True)
        if st.form_submit_button("Record payment", type="primary"):
            args = [int(invoice), method, reference or None, "Y" if approved else "N"]
            with conn.cursor() as cur:
                in_out = cur.var(oracledb.NUMBER)      # IN OUT: goes in as the amount, comes back as the balance
                in_out.setvalue(0, amount)
            if result := call(f"{package}prc_record_payment", [*args, in_out]):
                st.success(f"Recorded. Balance still to pay: {int(result[4]):,} RWF.")


def page_search():
    st.header("Search sessions")
    st.caption("Try an attack in the platform box, for example:  web' OR '1'='1")
    platform = st.text_input("Platform (ios, android or web)", "web")
    sort_by = st.selectbox("Sort by", ["STARTED_AT", "ENERGY_KWH", "DURATION_HOURS", "AMOUNT_RWF"])
    with conn.cursor() as cur:
        cursor = cur.var(oracledb.CURSOR)
        cur.callproc(f"{OWNER}.prc_search_sessions", [platform, sort_by, cursor])
        rows = cursor.getvalue()
        data = pd.DataFrame(rows.fetchall(), columns=[c[0].lower() for c in rows.description])
    st.write(f"{len(data)} sessions (at most 50 are shown)")
    st.dataframe(data, hide_index=True)


def page_stations():
    st.header("Stations")
    data = query(f"SELECT * FROM {OWNER}.vw_station_status ORDER BY open_tickets DESC, status, station_id")
    for column, status in zip(st.columns(3), ["AVAILABLE", "IN_USE", "OUT_OF_SERVICE"]):
        column.metric(status.replace("_", " ").capitalize(), int((data.status == status).sum()))
    st.dataframe(data, hide_index=True)


def page_audit():
    st.header("Audit log")
    st.subheader("Allowed and refused attempts per user")
    st.dataframe(query(f"""SELECT db_user, SUM(CASE result WHEN 'ALLOWED' THEN 1 ELSE 0 END) AS allowed,
                                  SUM(CASE result WHEN 'DENIED' THEN 1 ELSE 0 END) AS denied
                           FROM {OWNER}.audit_log GROUP BY db_user ORDER BY denied DESC"""), hide_index=True)
    st.subheader("Latest attempts")
    only_denied = st.checkbox("Show only refused attempts", value=True)
    st.dataframe(query(f"""SELECT audit_id, db_user, logged_at, rule_date, table_name, operation, result, message
                           FROM {OWNER}.audit_log WHERE :d = 0 OR result = 'DENIED'
                           ORDER BY audit_id DESC FETCH FIRST 100 ROWS ONLY""", d=int(only_denied)), hide_index=True)


PAGES = {
    "CLERK": {"Dashboard": page_dashboard, "Charge": page_charge, "Payments": page_payment, "Search": page_search, "Stations": page_stations},
    "CHANNEL": {"Charge": page_charge, "Payments": page_payment, "Stations": page_stations},
    "ANALYST": {"Dashboard": page_dashboard, "Audit log": page_audit, "Stations": page_stations},
}[prefix]
PAGES[st.sidebar.radio("Page", list(PAGES))]()
