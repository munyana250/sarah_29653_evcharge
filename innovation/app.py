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

import altair as alt
import oracledb
import pandas as pd
import streamlit as st
from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parent.parent / ".env")
OWNER = "sarah_admin"          # the schema that owns the objects (a constant, never user input)
ACCENT = "#0f766e"

ACCOUNTS = {
    "Employee desk": ("CLERK", "Staff account. The weekday and holiday rule applies."),
    "Driver self-service": ("CHANNEL", "Station account. Drivers can charge every day."),
    "Analyst": ("ANALYST", "Read-only account: reports and audit log."),
}

st.set_page_config(page_title="EV Charging Rwanda", page_icon=":material/ev_station:", layout="wide")


# Small style changes that the theme file cannot do: the page menu, the cards and the spacing
st.markdown("""<style>
  .block-container {padding-top: 2.2rem; max-width: 1280px;}
  h1 {font-size: 1.75rem !important; padding-bottom: 0 !important;}
  h3 {font-size: 1.05rem !important;}
  [data-testid="stMetric"], [data-testid="stForm"], .st-key-card_left, .st-key-card_right, .st-key-card_wide {background: #fff;}
  [data-testid="stMetricValue"] {font-size: 1.6rem; font-weight: 600;}
  .st-key-menu, .st-key-menu * {box-sizing: border-box;}
  .st-key-menu [data-testid="stElementContainer"], .st-key-menu [data-testid="stRadio"],
  .st-key-menu [role="radiogroup"], .st-key-menu [role="radiogroup"] > div {width: 100%;}
  .st-key-menu [role="radiogroup"] {gap: 2px;}
  .st-key-menu [data-testid="stRadioOption"] {width: 100%; padding: 8px 12px; border-radius: 6px; cursor: pointer;}
  .st-key-menu [data-testid="stRadioOption"] > div > div:not([data-testid]) {display: none;}   /* hide the round button */
  .st-key-menu [data-testid="stRadioOption"]:hover {background: #1f374f;}
  .st-key-menu [data-testid="stRadioOption"][data-selected="true"] {background: #0f766e;}
  .st-key-menu [data-testid="stRadioOption"]:has(input:focus-visible) {outline: 2px solid #fff;}
  [data-testid="stSidebar"] [data-testid="stCaptionContainer"] {color: #b4c2d0; opacity: 1;}
  [data-testid="stSidebar"] [data-testid="stCaptionContainer"] p {color: #b4c2d0; margin-bottom: 4px;}
</style>""", unsafe_allow_html=True)


# ---------- database helpers ----------
def connect(prefix):
    """One connection per account and browser session."""
    key = f"connection_{prefix}"
    old = st.session_state.get(key)
    if old is None or not old.is_healthy():               # also reconnects after a database restart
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


# ---------- display helpers ----------
def header(title, subtitle):
    st.title(title, anchor=False)
    st.caption(subtitle)


def show_message():
    """Show a result once, after the page is refreshed."""
    if message := st.session_state.pop("message", None):
        st.success(message, icon=":material/check_circle:")


def show_day_rule():
    row = query(f"SELECT {OWNER}.fn_business_date AS d, {OWNER}.fn_check_day AS decision FROM dual").iloc[0]
    day = f"{row.d:%A %d %B %Y}"
    if row.decision == "ALLOWED":
        st.info(f"{day}: changes are allowed.", icon=":material/lock_open:")
    else:
        st.warning(f"{day} is a {row.decision.lower()}: the database will refuse changes by employees.", icon=":material/lock:")


def bars(data, x, y, x_title, y_title, sort=None, horizontal=False):
    """One bar chart style for the whole app. Hover a bar to read the exact number."""
    category = alt.Axis(title=None, labelAngle=0 if horizontal else -45, ticks=False, domainColor="#b8c1cc")
    number = alt.Axis(title=None, tickCount=5, format="~s", gridColor="#e8ebef", domain=False, ticks=False)
    base = alt.Chart(data).mark_bar(color=ACCENT, cornerRadiusEnd=3).encode(
        tooltip=[alt.Tooltip(f"{x}:N", title=x_title), alt.Tooltip(f"{y}:Q", title=y_title, format=",")])
    if horizontal:
        chart = base.encode(y=alt.Y(f"{x}:N", sort=sort, axis=category), x=alt.X(f"{y}:Q", axis=number))
    else:
        chart = base.encode(x=alt.X(f"{x}:N", sort=sort, axis=category), y=alt.Y(f"{y}:Q", axis=number))
    st.altair_chart(chart.properties(height=270, background="#ffffff").configure_axis(labelColor="#52606d", labelFontSize=12, labelFont="sans-serif").configure_view(stroke=None),
                    width="stretch", theme=None)


NAMES = {  # database column -> heading on the screen
    "session_id": "Session", "driver_id": "Driver", "station_id": "Station", "site_id": "Site", "invoice_id": "Invoice",
    "platform_name": "Platform", "facility_type": "Facility type", "status": "Status", "open_tickets": "Open tickets",
    "started_at": "Started", "energy_kwh": "Energy (kWh)", "duration_hours": "Hours", "amount_rwf": "Amount (RWF)",
    "paid_rwf": "Paid (RWF)", "balance_rwf": "Balance (RWF)", "due_date": "Due date", "audit_id": "No.", "db_user": "User",
    "logged_at": "Time", "rule_date": "Date checked", "table_name": "Table", "operation": "Operation", "result": "Result",
    "message": "Message", "allowed": "Allowed", "denied": "Denied", "month": "Month", "sessions": "Sessions",
    "billed_rwf": "Billed (RWF)", "ticket_id": "Ticket", "fault_description": "Fault", "opened_at": "Reported",
}


def table(data, **options):
    columns = {}
    for name in data.columns:
        label = NAMES.get(name, name.replace("_", " ").capitalize())
        if name.endswith("_rwf"):
            columns[name] = st.column_config.NumberColumn(label, format="localized")
        elif name in ("due_date", "rule_date"):
            columns[name] = st.column_config.DateColumn(label, format="DD MMM YYYY")
        elif name in ("started_at", "logged_at", "opened_at"):
            columns[name] = st.column_config.DatetimeColumn(label, format="DD MMM YYYY, HH:mm")
        else:
            columns[name] = st.column_config.Column(label, width="large" if name == "message" else None)
    st.dataframe(data, hide_index=True, width="stretch", column_config=columns, **options)


# ---------- pages ----------
def page_dashboard():
    header("Dashboard", "Charging activity and income, read live from the database")
    sites = query(f"SELECT DISTINCT site_id FROM {OWNER}.vw_monthly_site_summary ORDER BY site_id").site_id
    years = query(f"SELECT DISTINCT EXTRACT(YEAR FROM month_start) AS y FROM {OWNER}.vw_monthly_site_summary ORDER BY y").y
    left, right, _ = st.columns([1, 1, 2])
    site_choice = left.selectbox("Site", ["All sites", *sites])
    year_choice = right.selectbox("Year", ["All years", *years])
    binds = {"site": None if site_choice == "All sites" else int(site_choice),
             "year": None if year_choice == "All years" else int(year_choice)}

    # The same two filters apply to every number and chart on this page
    total = query(f"""SELECT COUNT(*) AS sessions, NVL(ROUND(SUM(d.energy_kwh)),0) AS kwh, NVL(SUM(d.amount_rwf),0) AS billed,
                             COUNT(DISTINCT d.driver_id) AS drivers, NVL(SUM(b.balance_rwf),0) AS owed
                      FROM {OWNER}.vw_session_details d LEFT JOIN {OWNER}.vw_invoice_balance b ON b.invoice_id = d.invoice_id
                      WHERE (:site IS NULL OR d.site_id = :site)
                      AND   (:year IS NULL OR EXTRACT(YEAR FROM d.started_at) = :year)""", **binds).iloc[0]
    for column, (label, value) in zip(st.columns(5), [
        ("Sessions", f"{total.sessions:,}"), ("Drivers", f"{total.drivers:,}"), ("Energy (kWh)", f"{total.kwh:,}"),
        ("Billed (RWF)", f"{total.billed:,}"), ("Still owed (RWF)", f"{total.owed:,}"),
    ]):
        column.metric(label, value, border=True)

    where = "WHERE (:site IS NULL OR site_id = :site) AND (:year IS NULL OR EXTRACT(YEAR FROM month_start) = :year)"
    monthly = query(f"""SELECT TO_CHAR(month_start,'YYYY-MM') AS month, SUM(sessions) AS sessions, SUM(billed_rwf) AS billed_rwf
                        FROM {OWNER}.vw_monthly_site_summary {where}
                        GROUP BY TO_CHAR(month_start,'YYYY-MM') ORDER BY month""", **binds)
    if monthly.empty:
        st.info("No sessions for this site and year.")
        return
    left, right = st.columns(2)
    with left.container(border=True, key="card_left"):
        st.subheader("Sessions per month", anchor=False)
        bars(monthly, "month", "sessions", "Month", "Sessions")
    with right.container(border=True, key="card_right"):
        st.subheader("Billed per month (RWF)", anchor=False)
        bars(monthly, "month", "billed_rwf", "Month", "RWF")
    if binds["site"] is None:
        top = query(f"""SELECT TO_CHAR(site_id) AS site, SUM(billed_rwf) AS billed_rwf FROM {OWNER}.vw_monthly_site_summary {where}
                        GROUP BY site_id HAVING SUM(billed_rwf) > 0 ORDER BY billed_rwf DESC FETCH FIRST 8 ROWS ONLY""", **binds)
        if not top.empty:
            with st.container(border=True, key="card_wide"):
                st.subheader("Sites with the highest income (RWF)", anchor=False)
                bars(top, "site", "billed_rwf", "Site", "RWF", sort="-x", horizontal=True)
    with st.expander("Monthly figures"):
        table(monthly)
    st.caption("The history is from a US workplace dataset (2014 to 2015), converted to RWF at one fixed rate. "
               "New sessions use our RWF tariff. Months without sessions are not shown.")


def page_charge():
    header("Charging", "Start and stop a charging session")
    package = "pkg_charging." if prefix == "CLERK" else ""     # staff use the package, the channel the single procedures
    if prefix == "CLERK":
        show_day_rule()
    show_message()
    start, end = st.columns(2)
    with start.form("start"):
        st.subheader("Start a session", anchor=False)
        free = query(f"SELECT station_id FROM {OWNER}.vw_station_status WHERE status = 'AVAILABLE' ORDER BY station_id").station_id
        driver = st.number_input("Driver number", value=30828105, step=1)
        station = st.selectbox("Available station", free)
        if st.form_submit_button("Start charging", type="primary", icon=":material/bolt:", disabled=free.empty):
            if result := call(f"{package}prc_start_session", [int(driver), int(station), oracledb.NUMBER]):
                st.session_state["session_id"] = int(result[2])
                st.session_state["message"] = f"Session {int(result[2])} is open at station {station}."
                st.rerun()
    with end.form("end"):
        st.subheader("Stop a session", anchor=False)
        left, right = st.columns(2)
        session = left.number_input("Session number", value=st.session_state.get("session_id", 0), step=1)
        energy = right.number_input("Energy delivered (kWh)", value=10.0, step=0.5)
        fault = st.text_input("Fault to report", placeholder="Leave empty if there is none")
        if st.form_submit_button("Stop charging", type="primary", icon=":material/stop_circle:"):
            if result := call(f"{package}prc_end_session", [int(session), energy, fault or None, oracledb.NUMBER, oracledb.NUMBER]):
                cost, invoice = result[3], result[4]
                if invoice:
                    st.session_state["invoice_id"] = int(invoice)
                st.session_state["message"] = (f"Session closed. Cost: {int(cost):,} RWF, invoice {int(invoice)}." if invoice
                                               else "Session closed. Nothing to pay.")
                st.rerun()


def page_payment():
    header("Payments", "Record a payment for an invoice")
    package = "pkg_charging." if prefix == "CLERK" else ""
    if prefix == "CLERK":
        show_day_rule()
    show_message()
    with st.form("payment"):
        left, middle, right = st.columns(3)
        invoice = left.number_input("Invoice number", value=st.session_state.get("invoice_id", 0), step=1)
        amount = middle.number_input("Amount (RWF)", value=1000, step=100)
        method = right.selectbox("Method", ["MOMO", "CARD", "CASH"])
        reference = st.text_input("Provider reference", placeholder="Leave empty for cash")
        approved = st.checkbox("The provider approved the payment", value=True)
        if st.form_submit_button("Record payment", type="primary", icon=":material/payments:"):
            with conn.cursor() as cur:
                in_out = cur.var(oracledb.NUMBER)      # IN OUT: goes in as the amount, comes back as the balance
                in_out.setvalue(0, amount)
            args = [int(invoice), method, reference or None, "Y" if approved else "N", in_out]
            if result := call(f"{package}prc_record_payment", args):
                st.session_state["message"] = f"Recorded. Balance still to pay: {int(result[4]):,} RWF."
                st.rerun()                             # refresh the list of unpaid invoices
    if prefix == "CLERK":
        st.subheader("Unpaid invoices", anchor=False)
        unpaid = query(f"""SELECT invoice_id, driver_id, amount_rwf, paid_rwf, balance_rwf, due_date, status
                           FROM {OWNER}.vw_invoice_balance WHERE balance_rwf > 0 ORDER BY due_date""")
        if unpaid.empty:
            st.caption("Every invoice is paid.")
        else:
            table(unpaid)


def page_search():
    header("Session search", "Find charging sessions by platform")
    left, right = st.columns(2)
    platform = left.text_input("Platform (ios, android or web)", "web")
    labels = {"STARTED_AT": "Start time", "ENERGY_KWH": "Energy", "DURATION_HOURS": "Duration", "AMOUNT_RWF": "Amount"}
    sort_by = right.selectbox("Sort by", list(labels), format_func=labels.get)
    try:
        with conn.cursor() as cur:
            cursor = cur.var(oracledb.CURSOR)
            cur.callproc(f"{OWNER}.prc_search_sessions", [platform, sort_by, cursor])
            rows = cursor.getvalue()
            data = pd.DataFrame(rows.fetchall(), columns=[c[0].lower() for c in rows.description])
    except oracledb.DatabaseError as error:
        st.error(error.args[0].message.split("\n")[0])
        return
    st.write(f"{len(data)} sessions (at most 50 are shown)")
    if not data.empty:
        table(data)
    st.caption("Security test: type  web' OR '1'='1  as the platform. It is treated as plain text, so it finds nothing.")


def page_stations():
    header("Stations", "Current state of every charging station")
    data = query(f"SELECT * FROM {OWNER}.vw_station_status ORDER BY open_tickets DESC, status, station_id")
    labels = {"AVAILABLE": "Available", "IN_USE": "In use", "OUT_OF_SERVICE": "Out of service"}
    for column, (status, label) in zip(st.columns(4), labels.items()):
        column.metric(label, int((data.status == status).sum()), border=True)
    choice = st.selectbox("Show", ["All stations", *labels.values()])
    data["status"] = data.status.map(labels)
    table(data if choice == "All stations" else data[data.status == choice])


def page_maintenance():
    header("Maintenance", "Faults reported at the stations")
    show_day_rule()
    show_message()
    tickets = query(f"SELECT * FROM {OWNER}.vw_open_ticket ORDER BY opened_at, ticket_id")
    if tickets.empty:
        st.info("No open faults.", icon=":material/check_circle:")
        return
    table(tickets)
    faults = {int(t.ticket_id): f"Ticket {t.ticket_id}: station {t.station_id}, {t.fault_description}" for t in tickets.itertuples()}
    with st.form("repair"):
        st.subheader("Close a repaired fault", anchor=False)
        ticket = st.selectbox("Fault", list(faults), format_func=faults.get)
        technician = st.number_input("Employee number of the technician", value=4, step=1)
        if st.form_submit_button("Mark as repaired", type="primary", icon=":material/build:"):
            if call("pkg_charging.prc_close_ticket", [ticket, int(technician)]):
                st.session_state["message"] = f"Ticket {ticket} is closed."
                st.rerun()


def page_audit():
    header("Audit log", "Every attempt to change data, allowed or denied")
    users = query(f"""SELECT db_user, SUM(CASE result WHEN 'ALLOWED' THEN 1 ELSE 0 END) AS allowed,
                             SUM(CASE result WHEN 'DENIED' THEN 1 ELSE 0 END) AS denied
                      FROM {OWNER}.audit_log GROUP BY db_user ORDER BY denied DESC""")
    for column, (label, value) in zip(st.columns(3), [("All attempts", users.allowed.sum() + users.denied.sum()),
                                                      ("Allowed", users.allowed.sum()), ("Denied", users.denied.sum())]):
        column.metric(label, f"{value:,}", border=True)
    st.subheader("Latest attempts", anchor=False)
    only_denied = st.checkbox("Show denied attempts only", value=True)
    table(query(f"""SELECT audit_id, logged_at, db_user, operation, table_name, result, message, rule_date
                    FROM {OWNER}.audit_log WHERE :d = 0 OR result = 'DENIED'
                    ORDER BY audit_id DESC FETCH FIRST 100 ROWS ONLY""", d=int(only_denied)))
    st.subheader("Attempts per user", anchor=False)
    table(users)


# ---------- sidebar: choose the role, then the page ----------
PAGES = {
    "CLERK": {"Dashboard": page_dashboard, "Charging": page_charge, "Payments": page_payment,
              "Session search": page_search, "Stations": page_stations, "Maintenance": page_maintenance},
    "CHANNEL": {"Charging": page_charge, "Payments": page_payment, "Stations": page_stations},
    "ANALYST": {"Dashboard": page_dashboard, "Audit log": page_audit, "Stations": page_stations},
}
ICONS = {"Dashboard": "dashboard", "Charging": "ev_station", "Payments": "payments", "Session search": "search",
         "Stations": "location_on", "Audit log": "fact_check", "Maintenance": "build"}

st.sidebar.markdown("### :material/ev_station: EV Charging Rwanda")
account = st.sidebar.selectbox("Signed in as", list(ACCOUNTS))
prefix, note = ACCOUNTS[account]
with st.sidebar.container(key="menu"):
    page = st.radio("Page", list(PAGES[prefix]), format_func=lambda p: f":material/{ICONS[p]}: {p}", label_visibility="collapsed")

try:
    conn = connect(prefix)
except (oracledb.Error, KeyError) as error:
    st.error(f"Cannot connect to the database: {error}. Is the container running, and is .env filled in?")
    st.stop()
who = query("SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS db_user FROM dual").iloc[0]
st.sidebar.divider()
st.sidebar.caption(f"{note}\n\nDatabase user: {who.db_user}\n\nPDB: {who.pdb}")

PAGES[prefix][page]()
