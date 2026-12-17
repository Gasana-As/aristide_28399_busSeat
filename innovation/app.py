"""
=====================================================================
 Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
 Project : BusSeat - Kigali Bus Card and Boarding System
 PDB     : b_28399_aristide_busseat_db
 File    : innovation/app.py                           (Phase VII)
 Purpose : Streamlit app connected LIVE to the Oracle PDB.
   The app only SHOWS data and CALLS the PL/SQL. Every business rule
   (balance, bus full, blocked card, weekday/holiday rule, audit) is
   enforced inside Oracle by the Phase V procedures and Phase VI
   triggers - the app cannot bypass them.
 Run     : see innovation/README.md
 Driver  : SQL*Plus (Oracle client) - python-oracledb was blocked by
           Windows Smart App Control on this laptop.
 Secrets : the password is read from the environment variable
           BUSSEAT_PASSWORD; it is never written in this file.
=====================================================================
"""
import io
import os
import re
import subprocess

import pandas as pd
import streamlit as st

DSN = os.getenv("BUSSEAT_DSN", "localhost:1521/b_28399_aristide_busseat_db")
USER = os.getenv("BUSSEAT_USER", "aristide_admin")
PASSWORD = os.getenv("BUSSEAT_PASSWORD")
SQLPLUS = os.getenv("BUSSEAT_SQLPLUS", "sqlplus")

st.set_page_config(page_title="BusSeat Kigali - 28399", layout="wide")


# ------------------------------------------------------------------ database
# The app reaches Oracle through SQL*Plus (Oracle's own signed client).
# python-oracledb was blocked on this laptop by Windows Smart App Control.
# The password goes in through standard input, never on the command line.
ERROR_LINE = re.compile(r"(ORA|PLS|SP2)-\d{4,5}.*")


class DbError(Exception):
    pass


def lit(text):
    """Make a safe SQL string literal: quotes are doubled, so typed text can
    never close the string and add SQL (no SQL injection)."""
    return "'" + str(text).replace("'", "''") + "'"


def run_sqlplus(body):
    script = (f'CONNECT {USER}/"{PASSWORD}"@{DSN}\n'
              "WHENEVER SQLERROR CONTINUE\n"
              f"{body}\nEXIT\n")
    try:
        done = subprocess.run([SQLPLUS, "-S", "-L", "/nolog"], input=script,
                              capture_output=True, text=True, timeout=120)
    except FileNotFoundError:
        raise DbError("sqlplus was not found. Set BUSSEAT_SQLPLUS to its full path.")
    out = done.stdout
    error = ERROR_LINE.search(out)
    if error:
        raise DbError(error.group(0).strip())
    return out


def query(sql):
    """Run a SELECT and return a DataFrame (SQL*Plus CSV output)."""
    out = run_sqlplus("SET MARKUP CSV ON QUOTE ON\nSET FEEDBACK OFF\n"
                      "SET PAGESIZE 50000\nSET LINESIZE 32767\n"
                      f"{sql.strip().rstrip(';')};")
    text = out.strip()
    if not text:
        return pd.DataFrame()
    return pd.read_csv(io.StringIO(text))


def plsql(block):
    """Run a PL/SQL block; return the lines it printed with DBMS_OUTPUT."""
    out = run_sqlplus("SET SERVEROUTPUT ON\nSET FEEDBACK OFF\n"
                      f"{block.strip()}\n/")
    return [line for line in out.splitlines() if line.strip()]


if not PASSWORD:
    st.error("Set the environment variable BUSSEAT_PASSWORD first (see innovation/README.md).")
    st.stop()

try:
    pdb = query("SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual").iloc[0, 0]
except DbError as e:
    st.error(f"Cannot connect to Oracle: {e}")
    st.stop()

# ------------------------------------------------------------------ layout
st.title("🚌 BusSeat Kigali")
st.caption(f"Live on Oracle PDB **{pdb}** as **{USER}** · Student 28399 · Group B · "
           "data is SIMULATED")

page = st.sidebar.radio(
    "Screen",
    ["Agent centre (cards)", "Board a bus", "Risk dashboard", "Network change & audit"],
)

# ================================================================== 1. CARDS
if page == "Agent centre (cards)":
    st.header("Agent centre: card balance, top-up, card sale")

    card = st.text_input("Card number", "TG1479208041").strip().upper()
    if st.button("Check balance"):
        try:
            bal = int(query(f"SELECT fn_card_balance({lit(card)}) AS b FROM dual").iloc[0, 0])
            st.metric("Balance (RWF)", f"{bal:,}")
        except DbError as e:
            st.error(str(e))

    st.subheader("Top up")
    centres = query("SELECT center_id, center_name FROM agent_center ORDER BY center_name")
    channels = query("SELECT channel_name FROM payment_channel ORDER BY channel_name")
    c1, c2, c3 = st.columns(3)
    centre = c1.selectbox("Agent centre", centres["CENTER_NAME"])
    channel = c2.selectbox("Paid by", channels["CHANNEL_NAME"])
    amount = c3.number_input("Amount (RWF)", min_value=0, max_value=200000,
                             value=1000, step=100)
    if st.button("Top up card"):
        centre_id = int(centres.loc[centres["CENTER_NAME"] == centre, "CENTER_ID"].iloc[0])
        try:
            lines = plsql(f"""DECLARE b NUMBER; BEGIN
                pr_top_up_card({lit(card)}, {centre_id}, {lit(channel)}, {int(amount)}, b);
                DBMS_OUTPUT.PUT_LINE(b); END;""")
            st.success(f"Done. New balance: {int(lines[-1]):,} RWF")
        except DbError as e:
            st.error(str(e))

    st.subheader("Sell a new card (500 RWF)")
    n1, n2 = st.columns(2)
    new_card = n1.text_input("New card number (TG + 10 digits)", "").strip().upper()
    ages = query("SELECT DISTINCT age_group FROM bus_card ORDER BY 1")
    age = n2.selectbox("Age group", ages["AGE_GROUP"])
    if st.button("Sell card"):
        centre_id = int(centres.loc[centres["CENTER_NAME"] == centre, "CENTER_ID"].iloc[0])
        try:
            lines = plsql(f"""DECLARE c NUMBER; BEGIN
                pr_sell_card({lit(new_card)}, {lit(age)}, {centre_id}, c);
                DBMS_OUTPUT.PUT_LINE(c); END;""")
            st.success(f"Card {new_card} sold at {centre} (card id {lines[-1]}).")
        except DbError as e:
            st.error(str(e))

# ================================================================== 2. BOARD
elif page == "Board a bus":
    st.header("Bus card reader")
    routes = query("SELECT route_id, route_no FROM route ORDER BY route_no")
    r_no = st.selectbox("Route", routes["ROUTE_NO"])
    r_id = int(routes.loc[routes["ROUTE_NO"] == r_no, "ROUTE_ID"].iloc[0])
    trips = query(
        f"""SELECT t.trip_id, TO_CHAR(t.departure_at,'DD-MON HH24:MI') AS departure,
                  bt.type_name AS bus, bt.capacity,
                  fn_trip_passengers(t.trip_id)    AS passengers,
                  fn_trip_occupancy_pct(t.trip_id) AS pct_full
           FROM   trip t JOIN bus b ON b.bus_id = t.bus_id
                  JOIN bus_type bt ON bt.bus_type_id = b.bus_type_id
           WHERE  t.route_id = {int(r_id)}
           ORDER  BY t.departure_at FETCH FIRST 40 ROWS ONLY""")
    st.dataframe(trips, hide_index=True, use_container_width=True,
                 column_config={"PCT_FULL": st.column_config.ProgressColumn(
                     "% full", min_value=0, max_value=100, format="%.0f%%")})

    c1, c2 = st.columns(2)
    trip_id = c1.selectbox("Trip", trips["TRIP_ID"])
    card = c2.text_input("Card number", "TG1479208041").strip().upper()
    try:
        answer = query(f"SELECT fn_can_board({lit(card)}, {int(trip_id)}) AS a FROM dual").iloc[0, 0]
        (st.success if answer == "YES" else st.warning)(f"Reader check (fn_can_board): {answer}")
    except DbError as e:
        st.error(str(e))

    if st.button("Tap card"):
        try:
            lines = plsql(f"""DECLARE t NUMBER; b NUMBER; BEGIN
                pr_board_bus({lit(card)}, {int(trip_id)}, t, b);
                DBMS_OUTPUT.PUT_LINE(t || ',' || b); END;""")
            tap_id, bal = lines[-1].split(",")
            st.success(f"Welcome on board. Tap {tap_id}, balance left {int(bal):,} RWF")
        except DbError as e:
            st.error(str(e))

# ================================================================== 3. RISK
elif page == "Risk dashboard":
    st.header("Low-occupancy risk by route and hour")
    st.caption("risk score = 100 − average % full · HIGH ≥ 70 · computed by "
               "pkg_busseat_analytics (PL/SQL)")
    if st.button("Recompute now (pkg_busseat_analytics.pr_refresh_stats)"):
        try:
            lines = plsql("""DECLARE n PLS_INTEGER; BEGIN
                pkg_busseat_analytics.pr_refresh_stats(n);
                DBMS_OUTPUT.PUT_LINE(n); END;""")
            st.success(f"{lines[-1]} route/hour slots recomputed.")
        except DbError as e:
            st.error(str(e))

    stats = query(
        """SELECT r.route_no, s.hour_of_day, s.trips, s.passengers,
                  s.avg_occupancy_pct, s.risk_score, s.risk_level
           FROM   route_hour_stats s JOIN route r ON r.route_id = s.route_id""")
    k1, k2, k3, k4 = st.columns(4)
    k1.metric("Route/hour slots", len(stats))
    k2.metric("HIGH risk", int((stats["RISK_LEVEL"] == "HIGH").sum()))
    k3.metric("MEDIUM risk", int((stats["RISK_LEVEL"] == "MEDIUM").sum()))
    k4.metric("LOW risk", int((stats["RISK_LEVEL"] == "LOW").sum()))

    levels = st.multiselect("Show levels", ["HIGH", "MEDIUM", "LOW"], ["HIGH"])
    view = stats[stats["RISK_LEVEL"].isin(levels)].sort_values(
        ["RISK_SCORE", "TRIPS"], ascending=[False, False])
    st.dataframe(view, hide_index=True, use_container_width=True,
                 column_config={"RISK_SCORE": st.column_config.ProgressColumn(
                     "Risk score", min_value=0, max_value=100, format="%.1f")})

    st.subheader("Average % full by departure hour")
    by_hour = (stats.groupby("HOUR_OF_DAY")["AVG_OCCUPANCY_PCT"].mean()
               .rename("avg % full"))
    st.bar_chart(by_hour)

# ================================================================== 4. RULE
else:
    st.header("Network change (weekday / holiday rule) and audit log")
    rule = query("SELECT fn_dml_allowed(SYSDATE) AS answer FROM dual").iloc[0, 0]
    (st.success if rule == "ALLOWED" else st.warning)(f"Right now: {rule}")

    routes = query("SELECT route_no, fare_rwf FROM route ORDER BY route_no")
    c1, c2 = st.columns(2)
    r_no = c1.selectbox("Route", routes["ROUTE_NO"])
    old_fare = int(routes.loc[routes["ROUTE_NO"] == r_no, "FARE_RWF"].iloc[0])
    new_fare = c2.number_input("New fare (RWF)", min_value=0, value=old_fare, step=10)
    if st.button("Save new fare"):
        try:
            plsql(f"""BEGIN
                UPDATE route SET fare_rwf = {int(new_fare)} WHERE route_no = {int(r_no)};
                COMMIT; END;""")
            st.success("Fare changed (allowed today).")
        except DbError as e:
            st.error(f"Refused by the database trigger: {e}")

    st.subheader("Audit log (latest 15) - written even when the change is refused")
    st.dataframe(query(
        """SELECT audit_id, table_name, operation, row_key, db_user, status, reason,
                  TO_CHAR(action_at,'DD-MON HH24:MI:SS') AS at_time
           FROM   audit_log ORDER BY audit_id DESC FETCH FIRST 15 ROWS ONLY"""),
        hide_index=True, use_container_width=True)
